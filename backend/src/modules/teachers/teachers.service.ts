import { prisma } from '../../config/database';
import { SlotType } from '@prisma/client';
import { getCachedOrFetch, cacheInvalidatePrefix } from '../../lib/cache';

export async function listTeachers() {
  return getCachedOrFetch('teachers:list:v2', 120, async () => {
    return prisma.teacher.findMany({
      include: {
        user: {
          select: {
            id: true,
            firstName: true,
            lastName: true,
            email: true,
            avatarUrl: true,
            languagePref: true,
          },
        },
        timeSlots: {
          where: { isAvailable: true },
          select: {
            id: true,
            dayOfWeek: true,
            startTime: true,
            endTime: true,
            slotType: true,
            isBooked: true,
          },
        },
        lessons: {
          where: {
            status: 'SCHEDULED',
            scheduledAt: { gte: new Date(Date.now() - 24 * 60 * 60 * 1000) },
          },
          select: {
            id: true,
            scheduledAt: true,
            durationMinutes: true,
            lessonType: true,
            status: true,
          },
        },
        _count: {
          select: { lessons: true },
        },
      },
    });
  });
}

export async function getTeacherById(id: string) {
  const teacher = await prisma.teacher.findFirst({
    where: {
      OR: [{ id }, { userId: id }],
    },
    include: {
      user: {
        select: {
          id: true,
          firstName: true,
          lastName: true,
          email: true,
          avatarUrl: true,
        },
      },
      timeSlots: true,
    },
  });

  if (!teacher) throw { status: 404, message: 'Teacher not found' };
  return teacher;
}

export async function getTeacherRef(id: string) {
  const teacher = await prisma.teacher.findFirst({
    where: {
      OR: [{ id }, { userId: id }],
    },
    select: {
      id: true,
      userId: true,
      defaultZoomLink: true,
    },
  });

  if (!teacher) throw { status: 404, message: 'Teacher not found' };
  return teacher;
}

export async function getTeacherCalendar(teacherIdOrUserId: string) {
  const teacher = await getTeacherRef(teacherIdOrUserId);

  return getCachedOrFetch(`teachers:calendar:${teacher.id}`, 15, async () => {
    // Window lessons to past 30 days and all future lessons to eliminate historical payload bloat
    const thirtyDaysAgo = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000);

    const [lessons, slots] = await Promise.all([
      prisma.lesson.findMany({
        where: {
          teacherId: teacher.id,
          scheduledAt: { gte: thirtyDaysAgo },
        },
        include: {
          student: {
            include: {
              user: { select: { firstName: true, lastName: true, email: true, avatarUrl: true } },
              equippedAvatarFrame: true,
              equippedNickname: true,
            },
          },
          sessionType: true,
        },
        orderBy: { scheduledAt: 'asc' },
      }),
      prisma.timeSlot.findMany({
        where: { teacherId: teacher.id },
        orderBy: [{ date: 'asc' }, { dayOfWeek: 'asc' }, { startTime: 'asc' }],
      }),
    ]);

    return { lessons, slots, defaultZoomLink: teacher.defaultZoomLink };
  });
}

export async function getTeacherSlots(teacherIdOrUserId: string) {
  const teacher = await getTeacherRef(teacherIdOrUserId);
  return getCachedOrFetch(`teachers:slots:${teacher.id}`, 15, async () => {
    return prisma.timeSlot.findMany({
      where: { teacherId: teacher.id },
      orderBy: [{ date: 'asc' }, { dayOfWeek: 'asc' }, { startTime: 'asc' }],
    });
  });
}

/**
 * Teachers plan open available slots up to 45 coming days ahead.
 * No duration locked here; students choose duration/sessionType during booking.
 */
export async function addSlot(
  teacherIdOrUserId: string,
  data: {
    date?: string | Date;
    dayOfWeek?: number;
    startTime: string;
    endTime?: string;
    durationMinutes?: number;
    slotType?: SlotType;
    zoomLink?: string;
    saveAsDefault?: boolean;
  }
) {
  const teacher = await getTeacherRef(teacherIdOrUserId);

  let slotDate: Date | null = null;
  if (data.date) {
    slotDate = new Date(data.date);
    const now = new Date();
    const maxDate = new Date(now.getTime() + 45 * 24 * 60 * 60 * 1000); // Strict 45 days limit

    if (slotDate > maxDate) {
      throw { status: 400, message: 'Open time slots can only be planned up to 45 days in advance.' };
    }
  }

  const zoomUrl = data.zoomLink?.trim() || teacher.defaultZoomLink || 'https://zoom.us/j/engrew-live';

  if (data.saveAsDefault || !teacher.defaultZoomLink) {
    await prisma.teacher.update({
      where: { id: teacher.id },
      data: { defaultZoomLink: zoomUrl },
    });
  }

  const created = await prisma.timeSlot.create({
    data: {
      teacherId: teacher.id,
      date: slotDate,
      dayOfWeek: data.dayOfWeek !== undefined ? Number(data.dayOfWeek) : (slotDate ? slotDate.getDay() : 0),
      startTime: data.startTime,
      endTime: data.endTime || null,
      slotType: data.slotType || SlotType.REGULAR,
      isAvailable: true,
      isBooked: false,
      zoomLink: zoomUrl,
    },
  });

  await cacheInvalidatePrefix('teachers:');
  return created;
}

export async function deleteSlot(slotId: string) {
  const deleted = await prisma.timeSlot.delete({
    where: { id: slotId },
  });
  await cacheInvalidatePrefix('teachers:');
  return deleted;
}

export async function updateTeacherZoomLink(teacherIdOrUserId: string, zoomLink: string) {
  const teacher = await getTeacherRef(teacherIdOrUserId);
  const trimmed = zoomLink.trim();
  if (!trimmed || (!trimmed.startsWith('http://') && !trimmed.startsWith('https://'))) {
    throw { status: 400, message: 'Zoom link must be a valid URL starting with https:// or http://' };
  }

  const updated = await prisma.teacher.update({
    where: { id: teacher.id },
    data: { defaultZoomLink: trimmed },
  });

  // Automatically update any open unbooked slots that might have had missing or placeholder zoom link
  await prisma.timeSlot.updateMany({
    where: {
      teacherId: teacher.id,
      isBooked: false,
      OR: [
        { zoomLink: null },
        { zoomLink: '' },
        { zoomLink: 'https://zoom.us/j/engrew-live' },
      ],
    },
    data: { zoomLink: trimmed },
  });

  await cacheInvalidatePrefix('teachers:');
  return updated;
}

export async function addSlotsBatch(
  teacherIdOrUserId: string,
  data: {
    dayOfWeek?: number;
    daysOfWeek?: number[];
    slots: Array<{ startTime: string; endTime?: string }>;
    slotType?: 'REGULAR' | 'ONE_TIME';
    zoomLink?: string;
  }
) {
  const teacher = await getTeacherRef(teacherIdOrUserId);
  const zoomUrl = data.zoomLink?.trim() || teacher.defaultZoomLink || 'https://zoom.us/j/engrew-live';

  const targetDays =
    data.daysOfWeek && data.daysOfWeek.length > 0
      ? Array.from(new Set(data.daysOfWeek.map((d) => Number(d)).filter((d) => d >= 0 && d <= 6)))
      : data.dayOfWeek !== undefined
        ? [Number(data.dayOfWeek)]
        : [];

  if (targetDays.length === 0) {
    throw { status: 400, message: 'At least one day of the week is required.' };
  }

  const existing = await prisma.timeSlot.findMany({
    where: {
      teacherId: teacher.id,
      dayOfWeek: { in: targetDays },
    },
    select: { dayOfWeek: true, startTime: true },
  });
  const existingKeys = new Set(existing.map((s) => `${s.dayOfWeek}:${s.startTime}`));

  const slotTypeEnum = data.slotType === 'ONE_TIME' ? SlotType.ONE_TIME : SlotType.REGULAR;
  const slotsToCreate: Array<{
    teacherId: string;
    dayOfWeek: number;
    startTime: string;
    endTime: string | null;
    slotType: SlotType;
    isAvailable: boolean;
    isBooked: boolean;
    zoomLink: string;
  }> = [];

  for (const day of targetDays) {
    for (const s of data.slots) {
      const key = `${day}:${s.startTime}`;
      if (!existingKeys.has(key)) {
        existingKeys.add(key);
        slotsToCreate.push({
          teacherId: teacher.id,
          dayOfWeek: day,
          startTime: s.startTime,
          endTime: s.endTime || null,
          slotType: slotTypeEnum,
          isAvailable: true,
          isBooked: false,
          zoomLink: zoomUrl,
        });
      }
    }
  }

  if (slotsToCreate.length > 0) {
    await prisma.timeSlot.createMany({
      data: slotsToCreate,
    });
  }

  await cacheInvalidatePrefix('teachers:');
  return { addedCount: slotsToCreate.length, daysCount: targetDays.length };
}

export async function clearDaySlots(teacherIdOrUserId: string, dayOfWeek: number) {
  const teacher = await getTeacherRef(teacherIdOrUserId);
  const deleted = await prisma.timeSlot.deleteMany({
    where: {
      teacherId: teacher.id,
      dayOfWeek: Number(dayOfWeek),
      isBooked: false,
    },
  });
  await cacheInvalidatePrefix('teachers:');
  return { deletedCount: deleted.count };
}

export async function copyDaySlots(
  teacherIdOrUserId: string,
  data: {
    sourceDayOfWeek: number;
    targetDaysOfWeek: number[];
  }
) {
  const teacher = await getTeacherRef(teacherIdOrUserId);
  const sourceSlots = await prisma.timeSlot.findMany({
    where: {
      teacherId: teacher.id,
      dayOfWeek: Number(data.sourceDayOfWeek),
    },
  });

  if (sourceSlots.length === 0) {
    return { addedCount: 0 };
  }

  const zoomUrl = teacher.defaultZoomLink || 'https://zoom.us/j/engrew-live';
  const targetDays = data.targetDaysOfWeek.map((d) => Number(d));

  const existingAll = await prisma.timeSlot.findMany({
    where: {
      teacherId: teacher.id,
      dayOfWeek: { in: targetDays },
    },
    select: { dayOfWeek: true, startTime: true },
  });

  const existingByDay = new Map<number, Set<string>>();
  for (const row of existingAll) {
    if (!existingByDay.has(row.dayOfWeek)) existingByDay.set(row.dayOfWeek, new Set());
    existingByDay.get(row.dayOfWeek)!.add(row.startTime);
  }

  const allToCreate = targetDays.flatMap((targetDay) => {
    const existingTimes = existingByDay.get(targetDay) || new Set<string>();
    return sourceSlots
      .filter((s) => !existingTimes.has(s.startTime))
      .map((s) => ({
        teacherId: teacher.id,
        dayOfWeek: targetDay,
        startTime: s.startTime,
        endTime: s.endTime || null,
        slotType: SlotType.REGULAR,
        isAvailable: true,
        isBooked: false,
        zoomLink: s.zoomLink || zoomUrl,
      }));
  });

  if (allToCreate.length > 0) {
    await prisma.timeSlot.createMany({ data: allToCreate });
  }

  await cacheInvalidatePrefix('teachers:');
  return { addedCount: allToCreate.length };
}

export async function getTeacherStudents(teacherIdOrUserId: string) {
  const teacher = await getTeacherRef(teacherIdOrUserId);

  return getCachedOrFetch(`teachers:students:${teacher.id}`, 20, async () => {
    const teacherStudents = await prisma.student.findMany({
      where: {
        OR: [
          { lessons: { some: { teacherId: teacher.id } } },
          { homeworks: { some: { teacherId: teacher.id } } },
          { recordedSessions: { some: { teacherId: teacher.id } } },
          { freeTrials: { some: { teacherId: teacher.id } } },
        ],
      },
      include: {
        user: {
          select: { id: true, firstName: true, lastName: true, email: true, avatarUrl: true, createdAt: true },
        },
        levelModel: true,
        sessionBalances: {
          include: { sessionType: true },
        },
        packages: {
          where: { status: 'ACTIVE' },
          include: { package: true },
          orderBy: { createdAt: 'desc' },
          take: 1,
        },
        lessons: {
          where: { teacherId: teacher.id },
          include: { sessionType: true },
          orderBy: { scheduledAt: 'desc' },
          take: 50,
        },
        homeworks: {
          where: { teacherId: teacher.id },
          orderBy: { createdAt: 'desc' },
          take: 50,
        },
        gameUnlocks: {
          include: { game: { select: { id: true, title: true, gameType: true } } },
        },
        examAttempts: {
          include: { exam: { select: { id: true, title: true, levelId: true } } },
        },
        equippedAvatarFrame: true,
        equippedNickname: true,
      },
      orderBy: { createdAt: 'desc' },
    });

    const now = new Date();

    return teacherStudents.map((s) => {
      const teacherLessons = s.lessons || [];
      const completedLessons = teacherLessons.filter((l) => l.status === 'COMPLETED');
      const scheduledLessons = teacherLessons.filter(
        (l) => l.status === 'SCHEDULED' && new Date(l.scheduledAt) >= now
      );
      const nextLesson = scheduledLessons[0] || null;

      // Compute accurate package totals from active package and session balances
      const activePkg = (s as any).packages?.[0];
      const balanceRemaining = (s.sessionBalances || []).reduce(
        (sum: number, sb: any) => sum + Number(sb.balance || 0),
        0
      );
      const pkgRemainingFromRecord = activePkg
        ? Math.max(0, Number(activePkg.lessonsTotal || 0) - Number(activePkg.lessonsUsed || 0))
        : 0;
      const packageRemainingLessons =
        balanceRemaining > 0 ? balanceRemaining : pkgRemainingFromRecord;
      const packageTotalLessons = Math.max(
        Number(activePkg?.lessonsTotal || 0),
        completedLessons.length + packageRemainingLessons
      );

      return {
        ...s,
        student: s,
        stats: {
          totalLessons: teacherLessons.length,
          completedLessons: completedLessons.length,
          scheduledLessons: scheduledLessons.length,
          packageRemainingLessons,
          packageTotalLessons,
          nextLesson,
          lastLessonDate: completedLessons[0]?.scheduledAt || null,
          nextLessonDate: nextLesson?.scheduledAt || null,
          pendingHomework: (s.homeworks || []).filter((h: any) => h.status === 'SUBMITTED').length,
          homeworkTotal: (s.homeworks || []).length,
        },
      };
    });
  });
}
