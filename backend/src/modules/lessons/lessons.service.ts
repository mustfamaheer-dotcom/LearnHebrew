import { prisma } from '../../config/database';
import { awardCoinsForPoints } from '../store/store.service';
import { Prisma, SlotType, LessonStatus, AttendanceStatus, PointsEventType } from '@prisma/client';
import { logAuditEvent } from '../../utils/audit';
import { notificationService } from '../notifications/notifications.service';
import { cacheInvalidatePrefix } from '../../lib/cache';

export async function listLessons(filters: {
  studentId?: string;
  teacherId?: string;
  status?: LessonStatus;
  from?: Date;
  to?: Date;
  userRole?: string;
  userId?: string;
}) {
  const where: any = {};

  if (filters.status) where.status = filters.status;
  if (filters.from || filters.to) {
    where.scheduledAt = {};
    if (filters.from) where.scheduledAt.gte = filters.from;
    if (filters.to) where.scheduledAt.lte = filters.to;
  }

  // Resolve student and teacher filters in parallel
  const [resolvedStudent, resolvedTeacher] = await Promise.all([
    filters.userRole === 'STUDENT' && filters.userId
      ? prisma.student.findUnique({ where: { userId: filters.userId }, select: { id: true } })
      : filters.studentId
      ? prisma.student.findFirst({
          where: { OR: [{ id: filters.studentId }, { userId: filters.studentId }] },
          select: { id: true },
        })
      : Promise.resolve(null),
    filters.userRole === 'TEACHER' && filters.userId
      ? prisma.teacher.findUnique({ where: { userId: filters.userId }, select: { id: true } })
      : filters.teacherId
      ? prisma.teacher.findFirst({
          where: { OR: [{ id: filters.teacherId }, { userId: filters.teacherId }] },
          select: { id: true },
        })
      : Promise.resolve(null),
  ]);

  if (resolvedStudent) where.studentId = resolvedStudent.id;
  if (resolvedTeacher) where.teacherId = resolvedTeacher.id;

  return prisma.lesson.findMany({
    where,
    take: 250,
    include: {
      student: {
        include: {
          user: { select: { firstName: true, lastName: true, email: true, avatarUrl: true } },
          levelModel: true,
          equippedAvatarFrame: true,
          equippedNickname: true,
        },
      },
      teacher: {
        include: {
          user: { select: { firstName: true, lastName: true, email: true, avatarUrl: true } },
        },
      },
      sessionType: true,
      studentPackage: {
        select: {
          id: true,
          lessonsTotal: true,
          lessonsUsed: true,
          status: true,
          package: { select: { id: true, name: true, nameHe: true } },
        },
      },
      homework: true,
      feedback: true,
    },
    orderBy: { scheduledAt: 'desc' },
  });
}

/**
 * Books a lesson strictly from student's session type quota balance.
 * Validates 30-day package expiry, checks teacher open slot, and deducts 1 session atomicity.
 */
export async function bookLesson(data: {
  studentId: string;
  teacherId: string;
  scheduledAt: Date;
  sessionTypeId?: string;
  durationMinutes?: number;
  timeSlotId?: string;
  lessonType?: SlotType;
  zoomLink?: string;
  bookedById: string;
}) {
  const [student, teacher, booker, initialSessionType] = await Promise.all([
    prisma.student.findFirst({
      where: { OR: [{ id: data.studentId }, { userId: data.studentId }] },
      include: { user: true },
    }),
    prisma.teacher.findFirst({
      where: { OR: [{ id: data.teacherId }, { userId: data.teacherId }] },
    }),
    prisma.user.findUnique({
      where: { id: data.bookedById },
      select: { id: true, role: true },
    }),
    data.sessionTypeId
      ? prisma.sessionType.findUnique({ where: { id: data.sessionTypeId } })
      : prisma.sessionType.findFirst({
          where: { durationMinutes: data.durationMinutes || 25, isActive: true },
        }),
  ]);
  if (!student) throw { status: 404, message: 'Student not found' };
  if (!teacher) throw { status: 404, message: 'Teacher not found' };

  const isPrivileged = ['ADMIN', 'SUPER_ADMIN', 'SALES', 'CS'].includes(booker?.role || '');

  if (!isPrivileged && student.userId !== data.bookedById) {
    throw {
      status: 403,
      message: 'Access denied: You cannot book lessons using another student account.',
    };
  }

  // 1. Resolve SessionType (or fallback to first active session type)
  let sessionType = initialSessionType;
  if (!sessionType) {
    sessionType = await prisma.sessionType.findFirst({ where: { isActive: true }, orderBy: { sortOrder: 'asc' } });
  }

  const duration = sessionType?.durationMinutes || 25;

  // 2. Validate Session Balance Quota
  let userSessionBalance = null;
  if (sessionType) {
    userSessionBalance = await prisma.studentSessionBalance.findUnique({
      where: {
        studentId_sessionTypeId: {
          studentId: student.id,
          sessionTypeId: sessionType.id,
        },
      },
    });
  }

  const hasSessionBalance = (userSessionBalance?.balance || 0) > 0;

  if (!isPrivileged) {
    if (!hasSessionBalance) {
      throw {
        status: 400,
        message: `لقد استنفدت جميع حصص باقتك الحالية. لتجديد الباقة وحجز حصص جديدة، يرجى التواصل معنا عبر واتساب / You have completed all sessions in your package. Please contact Engrew on WhatsApp to renew your package.`,
      };
    }
  }

  // Conflict prevention: check if another scheduled lesson overlaps with [newStart, newEnd]
  const newStart = new Date(data.scheduledAt);
  const newEnd = new Date(newStart.getTime() + duration * 60 * 1000);
  const minSearch = new Date(newStart.getTime() - 2 * 60 * 60 * 1000);
  const maxSearch = new Date(newEnd.getTime() + 2 * 60 * 60 * 1000);

  const existingLessons = await prisma.lesson.findMany({
    where: {
      teacherId: teacher.id,
      status: 'SCHEDULED',
      scheduledAt: {
        gte: minSearch,
        lte: maxSearch,
      },
    },
  });

  const conflictingLesson = existingLessons.find((l) => {
    const lStart = new Date(l.scheduledAt);
    const lEnd = new Date(lStart.getTime() + (l.durationMinutes || 25) * 60 * 1000);
    return newStart < lEnd && newEnd > lStart;
  });

  if (conflictingLesson) {
    throw { status: 409, message: 'Teacher already has a lesson scheduled during this time window' };
  }

  return prisma.$transaction(async (tx) => {
    let linkedStudentPackageId: string | undefined;

    // Deduct 1 session from balance if available & increment package usage
    if (userSessionBalance && userSessionBalance.balance > 0 && sessionType) {
      const newBal = userSessionBalance.balance - 1;
      await tx.studentSessionBalance.update({
        where: { id: userSessionBalance.id },
        data: { balance: newBal },
      });

      await tx.sessionBalanceLedger.create({
        data: {
          studentId: student.id,
          sessionTypeId: sessionType.id,
          delta: -1,
          balanceAfter: newBal,
          reason: 'LESSON_BOOKING',
          createdById: data.bookedById,
        },
      });

      // Track usage on student package
      const activePkg = await tx.studentPackage.findFirst({
        where: { studentId: student.id, status: 'ACTIVE' },
        orderBy: { startDate: 'asc' },
      });
      if (activePkg) {
        linkedStudentPackageId = activePkg.id;
        const newUsed = activePkg.lessonsUsed + 1;
        const isExhausted = newUsed >= activePkg.lessonsTotal;
        await tx.studentPackage.update({
          where: { id: activePkg.id },
          data: {
            lessonsUsed: newUsed,
            status: isExhausted ? 'COMPLETED' : 'ACTIVE',
          },
        });
      }
    }

    // Resolve Zoom Link
    let resolvedZoomLink = data.zoomLink?.trim();
    if (!resolvedZoomLink || resolvedZoomLink === 'https://zoom.us/j/engrew-live') {
      if (data.timeSlotId) {
        const slot = await tx.timeSlot.findUnique({ where: { id: data.timeSlotId } });
        if (slot?.zoomLink) resolvedZoomLink = slot.zoomLink;
      }
      if (!resolvedZoomLink && teacher.defaultZoomLink) {
        resolvedZoomLink = teacher.defaultZoomLink;
      }
      if (!resolvedZoomLink) {
        resolvedZoomLink = 'https://zoom.us/j/engrew-live';
      }
    }

    const lesson = await tx.lesson.create({
      data: {
        studentId: student.id,
        teacherId: teacher.id,
        timeSlotId: data.timeSlotId,
        studentPackageId: linkedStudentPackageId,
        sessionTypeId: sessionType?.id,
        scheduledAt: data.scheduledAt,
        durationMinutes: duration,
        lessonType: data.lessonType || SlotType.REGULAR,
        zoomLink: resolvedZoomLink,
        status: LessonStatus.SCHEDULED,
      },
      include: {
        student: { include: { user: true } },
        teacher: { include: { user: true } },
        sessionType: true,
      },
    });

    if (data.timeSlotId) {
      await tx.timeSlot.update({
        where: { id: data.timeSlotId },
        data: { isAvailable: false, isBooked: true },
      });
    }

    await logAuditEvent({
      userId: data.bookedById,
      action: 'LESSON_BOOKED_SESSION_BALANCE',
      entityType: 'Lesson',
      entityId: lesson.id,
      metaJson: {
        sessionType: sessionType?.name,
        duration,
        scheduledAt: data.scheduledAt,
      },
    });

    notificationService.notifyBookingCreated(lesson as any).catch((err) =>
      console.error('[Notification Trigger Error - notifyBookingCreated]', err)
    );

    cacheInvalidatePrefix('teachers');
    cacheInvalidatePrefix('student:');

    return lesson;
  });
}

/**
 * Book Fixed Weekly Recurring Lessons (Regular Booking):
 * Automatically books recurring weekly slots across 4 weeks for the month.
 * Validates maximum allowed weekly slots based on monthly package:
 *   - 4 sessions/month -> Max 1 weekly regular slot (4 total)
 *   - 8 sessions/month -> Max 2 weekly regular slots (8 total)
 *   - 12 sessions/month -> Max 3 weekly regular slots (12 total)
 *   - 16 sessions/month -> Max 4 weekly regular slots (16 total)
 * Validates collision across all target dates and deducts sessions from balance.
 */
export async function bookRegularLessons(data: {
  studentId: string;
  teacherId: string;
  sessionTypeId?: string;
  durationMinutes?: number;
  recurringSlots: Array<{
    dayOfWeek: number; // 0=Sun..6=Sat
    startTime: string; // "HH:mm" e.g. "10:00"
  }>;
  zoomLink?: string;
  bookedById: string;
  weeksCount?: number; // default 4 weeks
}) {
  const weeksCount = data.weeksCount && data.weeksCount > 0 ? data.weeksCount : 4;

  if (!data.recurringSlots || data.recurringSlots.length === 0) {
    throw { status: 400, message: 'Please select at least one weekly regular slot.' };
  }

  const student = await prisma.student.findFirst({
    where: { OR: [{ id: data.studentId }, { userId: data.studentId }] },
    include: {
      user: true,
      packages: {
        where: { status: 'ACTIVE' },
        include: { package: true },
        orderBy: { createdAt: 'desc' },
      },
    },
  });
  if (!student) throw { status: 404, message: 'Student not found' };

  const teacher = await prisma.teacher.findFirst({
    where: { OR: [{ id: data.teacherId }, { userId: data.teacherId }] },
  });
  if (!teacher) throw { status: 404, message: 'Teacher not found' };

  const booker = await prisma.user.findUnique({
    where: { id: data.bookedById },
  });
  const isPrivileged = ['ADMIN', 'SUPER_ADMIN', 'SALES', 'CS'].includes(booker?.role || '');

  if (!isPrivileged && student.userId !== data.bookedById) {
    throw {
      status: 403,
      message: 'Access denied: You cannot book lessons using another student account.',
    };
  }

  // 1. Calculate Maximum Allowed Regular Slots per week according to Package (4->1, 8->2, 12->3, 16->4, 20->5, 24->6, 28->7)
  const activeStudentPkg = student.packages?.[0];
  const pkgTotalLessons = activeStudentPkg?.package?.totalLessons || activeStudentPkg?.lessonsTotal || 0;

  let maxWeeklyRegularSlots = 1;
  if (pkgTotalLessons >= 4) {
    maxWeeklyRegularSlots = Math.min(7, Math.max(1, Math.floor(pkgTotalLessons / 4)));
  } else {
    // If no active package, check total available sessions
    const allBalances = await prisma.studentSessionBalance.findMany({ where: { studentId: student.id } });
    const totalAvail = allBalances.reduce((sum, b) => sum + (b.balance || 0), 0);
    maxWeeklyRegularSlots = Math.min(7, Math.max(1, Math.floor(totalAvail / 4)));
  }

  if (!isPrivileged && data.recurringSlots.length > maxWeeklyRegularSlots) {
    throw {
      status: 400,
      message: `Your monthly package (${pkgTotalLessons || 'custom'} sessions) allows a maximum of ${maxWeeklyRegularSlots} regular slot(s) per week (total ${maxWeeklyRegularSlots * weeksCount} sessions per month). You selected ${data.recurringSlots.length} weekly slots.`,
    };
  }

  // 2. Resolve SessionType & Duration
  let sessionType = null;
  if (data.sessionTypeId) {
    sessionType = await prisma.sessionType.findUnique({ where: { id: data.sessionTypeId } });
  } else {
    const dur = data.durationMinutes || 25;
    sessionType = await prisma.sessionType.findFirst({
      where: { durationMinutes: dur, isActive: true },
    });
  }

  if (!sessionType) {
    sessionType = await prisma.sessionType.findFirst({ where: { isActive: true }, orderBy: { sortOrder: 'asc' } });
  }
  const duration = sessionType?.durationMinutes || 25;

  // 3. Validate Balance
  const totalLessonsToBook = data.recurringSlots.length * weeksCount;
  let userSessionBalance = null;
  if (sessionType) {
    userSessionBalance = await prisma.studentSessionBalance.findUnique({
      where: {
        studentId_sessionTypeId: {
          studentId: student.id,
          sessionTypeId: sessionType.id,
        },
      },
    });
  }

  const currentBalance = userSessionBalance?.balance || 0;
  if (!isPrivileged) {
    if (currentBalance < totalLessonsToBook) {
      throw {
        status: 400,
        message: `لقد استنفدت جميع حصص باقتك الحالية أو أن الرصيد المتبقي غير كافٍ. الرصيد الحالي: ${currentBalance}، المطلوب: ${totalLessonsToBook}. لتجديد الباقة وحجز حصص جديدة، يرجى التواصل معنا عبر واتساب / Insufficient package session balance for regular booking. Current balance: ${currentBalance}, required: ${totalLessonsToBook}. Please contact Engrew on WhatsApp to renew your package.`,
      };
    }
  }

  // 4. Calculate All Target Dates (Weeks 1 to weeksCount for each recurring slot) in Asia/Jerusalem timezone
  const now = new Date();
  const TZ = 'Asia/Jerusalem';
  const getIsraelYmdDow = (d: Date) => {
    const parts = new Intl.DateTimeFormat('en-CA', {
      timeZone: TZ,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      weekday: 'short',
    }).formatToParts(d);
    const get = (t: string) => parts.find((p) => p.type === t)?.value || '';
    const dowMap: Record<string, number> = { Sun: 0, Mon: 1, Tue: 2, Wed: 3, Thu: 4, Fri: 5, Sat: 6 };
    return {
      year: Number(get('year')),
      month: Number(get('month')),
      day: Number(get('day')),
      dow: dowMap[get('weekday')] ?? d.getUTCDay(),
    };
  };

  const israelWallClockToUtc = (year: number, month: number, day: number, hour: number, minute: number): Date => {
    // Iterative 2-pass exact conversion from Asia/Jerusalem wall-clock to UTC (DST-safe)
    let guess = new Date(Date.UTC(year, month - 1, day, hour, minute, 0, 0));
    for (let i = 0; i < 2; i++) {
      const p = new Intl.DateTimeFormat('en-CA', {
        timeZone: TZ,
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
        hour: '2-digit',
        minute: '2-digit',
        hour12: false,
      }).formatToParts(guess);
      const get = (t: string) => Number(p.find((x) => x.type === t)?.value || 0);
      const gh = get('hour') === 24 ? 0 : get('hour');
      const seenMs = Date.UTC(get('year'), get('month') - 1, get('day'), gh, get('minute'), 0, 0);
      const wantMs = Date.UTC(year, month - 1, day, hour, minute, 0, 0);
      guess = new Date(guess.getTime() + (wantMs - seenMs));
    }
    return guess;
  };

  const todayIl = getIsraelYmdDow(now);
  const targetSessions: Array<{ scheduledAt: Date; dayOfWeek: number; startTime: string }> = [];

  for (const slot of data.recurringSlots) {
    const [h, m] = slot.startTime.split(':').map(Number);
    let daysUntilFirst = (slot.dayOfWeek - todayIl.dow + 7) % 7;

    if (daysUntilFirst === 0) {
      const todaySlotUtc = israelWallClockToUtc(todayIl.year, todayIl.month, todayIl.day, h, m);
      if (todaySlotUtc.getTime() - now.getTime() < 2 * 60 * 60 * 1000) {
        daysUntilFirst = 7;
      }
    }

    for (let w = 0; w < weeksCount; w++) {
      const cal = new Date(Date.UTC(todayIl.year, todayIl.month - 1, todayIl.day + daysUntilFirst + w * 7));
      const scheduledAt = israelWallClockToUtc(
        cal.getUTCFullYear(),
        cal.getUTCMonth() + 1,
        cal.getUTCDate(),
        h,
        m
      );
      targetSessions.push({
        scheduledAt,
        dayOfWeek: slot.dayOfWeek,
        startTime: slot.startTime,
      });
    }
  }

  // 5. Conflict Prevention across ALL generated dates
  const minDate = new Date(Math.min(...targetSessions.map((s) => s.scheduledAt.getTime())) - 2 * 60 * 60 * 1000);
  const maxDate = new Date(Math.max(...targetSessions.map((s) => s.scheduledAt.getTime())) + 2 * 60 * 60 * 1000);

  const existingLessons = await prisma.lesson.findMany({
    where: {
      teacherId: teacher.id,
      status: 'SCHEDULED',
      scheduledAt: { gte: minDate, lte: maxDate },
    },
  });

  for (const target of targetSessions) {
    const tStart = target.scheduledAt.getTime();
    const tEnd = tStart + duration * 60 * 1000;

    const conflict = existingLessons.find((l) => {
      const lStart = new Date(l.scheduledAt).getTime();
      const lEnd = lStart + (l.durationMinutes || 25) * 60 * 1000;
      return tStart < lEnd && tEnd > lStart;
    });

    if (conflict) {
      const conflictDateStr = target.scheduledAt.toLocaleDateString('en-US', {
        weekday: 'short',
        month: 'short',
        day: 'numeric',
      });
      throw {
        status: 409,
        message: `Schedule conflict: Teacher already has a lesson booked on ${conflictDateStr} at ${target.startTime}. Please select an alternative regular slot.`,
      };
    }
  }

  // 6. Execute Transaction
  return prisma.$transaction(async (tx) => {
    if (userSessionBalance && userSessionBalance.balance >= totalLessonsToBook && sessionType) {
      const newBal = userSessionBalance.balance - totalLessonsToBook;
      await tx.studentSessionBalance.update({
        where: { id: userSessionBalance.id },
        data: { balance: newBal },
      });

      await tx.sessionBalanceLedger.create({
        data: {
          studentId: student.id,
          sessionTypeId: sessionType.id,
          delta: -totalLessonsToBook,
          balanceAfter: newBal,
          reason: 'REGULAR_WEEKLY_BOOKING',
          createdById: data.bookedById,
        },
      });

      // Track usage across student packages
      let remainingToDeduct = totalLessonsToBook;
      const activePkgs = await tx.studentPackage.findMany({
        where: { studentId: student.id, status: 'ACTIVE' },
        orderBy: { startDate: 'asc' },
      });
      for (const pkg of activePkgs) {
        if (remainingToDeduct <= 0) break;
        const remainingInPkg = Math.max(0, pkg.lessonsTotal - pkg.lessonsUsed);
        const take = Math.min(remainingToDeduct, remainingInPkg);
        if (take > 0) {
          const newUsed = pkg.lessonsUsed + take;
          remainingToDeduct -= take;
          await tx.studentPackage.update({
            where: { id: pkg.id },
            data: {
              lessonsUsed: newUsed,
              status: newUsed >= pkg.lessonsTotal ? 'COMPLETED' : 'ACTIVE',
            },
          });
        }
      }
    }

    const resolvedZoomLink =
      data.zoomLink?.trim() || teacher.defaultZoomLink || 'https://zoom.us/j/engrew-live';

    const createdLessons = [];
    for (const target of targetSessions) {
      const slotDateOnly = new Date(target.scheduledAt);
      slotDateOnly.setHours(0, 0, 0, 0);

      const matchingSlot = await tx.timeSlot.findFirst({
        where: {
          teacherId: teacher.id,
          startTime: target.startTime,
          OR: [
            { date: slotDateOnly },
            { dayOfWeek: target.dayOfWeek, date: null },
          ],
        },
      });

      if (matchingSlot && matchingSlot.date) {
        await tx.timeSlot.update({
          where: { id: matchingSlot.id },
          data: { isBooked: true, isAvailable: false },
        });
      }

      const lesson = await tx.lesson.create({
        data: {
          studentId: student.id,
          teacherId: teacher.id,
          timeSlotId: matchingSlot?.id,
          sessionTypeId: sessionType?.id,
          scheduledAt: target.scheduledAt,
          durationMinutes: duration,
          lessonType: SlotType.REGULAR,
          zoomLink: resolvedZoomLink,
          status: LessonStatus.SCHEDULED,
        },
        include: {
          student: { include: { user: true } },
          teacher: { include: { user: true } },
          sessionType: true,
        },
      });
      createdLessons.push(lesson);
    }

    await logAuditEvent({
      userId: data.bookedById,
      action: 'REGULAR_LESSONS_BOOKED',
      entityType: 'Lesson',
      entityId: createdLessons[0]?.id || 'bulk',
      metaJson: {
        totalLessons: createdLessons.length,
        slotsCount: data.recurringSlots.length,
        weeksCount,
        maxWeeklyAllowed: maxWeeklyRegularSlots,
      },
    });

    cacheInvalidatePrefix('teachers');
    cacheInvalidatePrefix('student:');

    return {
      message: `Successfully booked ${createdLessons.length} regular lessons across ${weeksCount} weeks!`,
      totalLessons: createdLessons.length,
      weeksCount,
      maxWeeklyAllowed: maxWeeklyRegularSlots,
      lessons: createdLessons,
    };
  });
}

/**
 * Teachers mark student attendance (ATTENDED or ABSENT)
 * Automatically triggers real-time notification to the student
 */
export async function markAttendance(
  lessonId: string,
  teacherUserId: string,
  status: AttendanceStatus
) {
  const lesson = await prisma.lesson.findUnique({
    where: { id: lessonId },
    include: {
      student: { include: { user: true } },
      teacher: { include: { user: true } },
    },
  });

  if (!lesson) throw { status: 404, message: 'Lesson not found' };

  const updated = await prisma.lesson.update({
    where: { id: lessonId },
    data: {
      attendanceStatus: status,
      attendanceMarkedAt: new Date(),
      attendanceMarkedById: teacherUserId,
    },
    include: {
      student: { include: { user: true } },
      teacher: { include: { user: true } },
    },
  });

  // Real-time notification dispatch
  const isAttended = status === AttendanceStatus.ATTENDED;
  await prisma.notification.create({
    data: {
      userId: lesson.student.userId,
      type: 'ATTENDANCE_MARKED',
      title: isAttended ? 'Attendance Confirmed' : 'Marked Absent',
      titleEn: isAttended ? 'Attendance Confirmed' : 'Marked Absent',
      titleHe: isAttended ? 'נוכחותך בשיעור אושרה בהצלחה' : 'סומנת כנעדר מהשיעור',
      body: isAttended
        ? `Your attendance for session with ${lesson.teacher.user.firstName} on ${new Date(lesson.scheduledAt).toLocaleDateString()} was marked as Attended.`
        : `You were marked absent for the session with ${lesson.teacher.user.firstName} on ${new Date(lesson.scheduledAt).toLocaleDateString()}.`,
      bodyEn: isAttended
        ? `Your attendance for session with ${lesson.teacher.user.firstName} on ${new Date(lesson.scheduledAt).toLocaleDateString()} was marked as Attended.`
        : `You were marked absent for the session with ${lesson.teacher.user.firstName} on ${new Date(lesson.scheduledAt).toLocaleDateString()}.`,
      bodyHe: isAttended
        ? `נוכחותך בשיעור עם ${lesson.teacher.user.firstName} אושרה בהצלחה.`
        : `סומנת כנעדר משיעורך עם ${lesson.teacher.user.firstName}.`,
    },
  });

  return updated;
}

export async function getLessonById(id: string) {
  const lesson = await prisma.lesson.findUnique({
    where: { id },
    include: {
      student: { include: { user: true } },
      teacher: { include: { user: true } },
      studentPackage: { include: { package: true } },
      sessionType: true,
      homework: true,
      feedback: true,
    },
  });

  if (!lesson) throw { status: 404, message: 'Lesson not found' };
  return lesson;
}

export async function updateLesson(
  id: string,
  data: {
    scheduledAt?: Date;
    zoomLink?: string | null;
    recordingUrl?: string | null;
    teacherNotes?: string | null;
    status?: LessonStatus;
  }
) {
  return prisma.lesson.update({
    where: { id },
    data,
    include: {
      student: { include: { user: true } },
      teacher: { include: { user: true } },
    },
  });
}

export async function cancelLesson(id: string, cancelledById: string, cancelReason?: string) {
  const lesson = await prisma.lesson.findUnique({ where: { id } });
  if (!lesson) throw { status: 404, message: 'Lesson not found' };

  return prisma.$transaction(async (tx) => {
    const updated = await tx.lesson.update({
      where: { id },
      data: {
        status: LessonStatus.CANCELLED,
        cancelledAt: new Date(),
        cancelledById,
        cancelReason,
      },
    });

    if (lesson.timeSlotId) {
      await tx.timeSlot.update({
        where: { id: lesson.timeSlotId },
        data: { isAvailable: true, isBooked: false },
      });
    }

    // Refund session back into student's session wallet if scheduled
    if (lesson.status === LessonStatus.SCHEDULED && lesson.sessionTypeId) {
      const balanceRec = await tx.studentSessionBalance.findUnique({
        where: {
          studentId_sessionTypeId: {
            studentId: lesson.studentId,
            sessionTypeId: lesson.sessionTypeId,
          },
        },
      });

      const newBal = (balanceRec?.balance || 0) + 1;

      await tx.studentSessionBalance.upsert({
        where: {
          studentId_sessionTypeId: {
            studentId: lesson.studentId,
            sessionTypeId: lesson.sessionTypeId,
          },
        },
        update: { balance: { increment: 1 } },
        create: {
          studentId: lesson.studentId,
          sessionTypeId: lesson.sessionTypeId,
          balance: 1,
        },
      });

      await tx.sessionBalanceLedger.create({
        data: {
          studentId: lesson.studentId,
          sessionTypeId: lesson.sessionTypeId,
          delta: 1,
          balanceAfter: newBal,
          reason: 'LESSON_REFUND',
          referenceId: lesson.id,
          createdById: cancelledById,
        },
      });

      // Restore package usage on the associated student package
      if (lesson.studentPackageId) {
        const pkg = await tx.studentPackage.findUnique({
          where: { id: lesson.studentPackageId },
        });
        if (pkg) {
          const newUsed = Math.max(0, pkg.lessonsUsed - 1);
          await tx.studentPackage.update({
            where: { id: pkg.id },
            data: {
              lessonsUsed: newUsed,
              status: 'ACTIVE',
            },
          });
        }
      }
    }

    cacheInvalidatePrefix('teachers');
    cacheInvalidatePrefix('student:');

    return updated;
  });
}

export async function completeLesson(id: string) {
  const lesson = await prisma.lesson.findUnique({
    where: { id },
    include: { studentPackage: true },
  });
  if (!lesson) throw { status: 404, message: 'Lesson not found' };
  if (lesson.status === LessonStatus.COMPLETED) return lesson;

  const rule = await prisma.pointRule.findUnique({
    where: { eventType: PointsEventType.LESSON_COMPLETED },
  });
  const pointsToAward = rule?.isActive ? rule.points : 50;

  return prisma.$transaction(async (tx) => {
    const updatedLesson = await tx.lesson.update({
      where: { id },
      data: { status: LessonStatus.COMPLETED },
    });

    const updatedStudent = await tx.student.update({
      where: { id: lesson.studentId },
      data: {
        totalPoints: { increment: pointsToAward },
        lastLessonAt: new Date(),
      },
      select: { totalPoints: true },
    });

    if (pointsToAward > 0) {
      const newPoints = updatedStudent.totalPoints;
      const previousPoints = newPoints - pointsToAward;
      await awardCoinsForPoints(lesson.studentId, previousPoints, newPoints, tx);
    }

    await tx.pointsLedger.create({
      data: {
        studentId: lesson.studentId,
        eventType: PointsEventType.LESSON_COMPLETED,
        points: pointsToAward,
        referenceId: lesson.id,
        description: `Completed ${lesson.durationMinutes || 25}-Minute Hebrew Session`,
      },
    });

    cacheInvalidatePrefix('teachers');
    cacheInvalidatePrefix('student:');
    cacheInvalidatePrefix('games:leaderboard');

    return updatedLesson;
  });
}

export async function rescheduleLesson(
  lessonId: string,
  userId: string,
  newTimeSlotId: string,
  newScheduledAt: Date
) {
  const lesson = await prisma.lesson.findUnique({
    where: { id: lessonId },
    include: { student: { include: { user: true } }, teacher: { include: { user: true } } },
  });

  if (!lesson) throw { status: 404, message: 'Lesson not found' };

  return prisma.$transaction(async (tx) => {
    if (lesson.timeSlotId) {
      await tx.timeSlot.update({ where: { id: lesson.timeSlotId }, data: { isAvailable: true, isBooked: false } });
    }

    await tx.timeSlot.update({ where: { id: newTimeSlotId }, data: { isAvailable: false, isBooked: true } });

    return tx.lesson.update({
      where: { id: lessonId },
      data: {
        timeSlotId: newTimeSlotId,
        scheduledAt: newScheduledAt,
      },
      include: {
        student: { include: { user: true } },
        teacher: { include: { user: true } },
      },
    });
  });
}

export async function saveRecording(id: string, recordingUrl: string) {
  return prisma.lesson.update({
    where: { id },
    data: { recordingUrl },
  });
}
