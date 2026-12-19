import { prisma } from '../../config/database';
import { FreeTrialStatus, Role } from '@prisma/client';
import { hashPassword } from '../../utils/password';
import { cacheInvalidatePrefix } from '../../lib/cache';

export interface CreateFreeTrialInput {
  studentName: string;
  studentEmail?: string | null;
  studentPhone: string;
  nativeLanguage?: string | null;
  targetLanguage?: string;
  levelEstimate?: string | null;
  studentId?: string | null;
  teacherId?: string | null;
  scheduledAt: string | Date;
  durationMinutes?: number;
  meetingLink?: string | null;
  source?: string | null;
  notes?: string | null;
}

export interface UpdateFreeTrialInput extends Partial<CreateFreeTrialInput> {
  status?: FreeTrialStatus;
  teacherFeedback?: string | null;
}

const TRIAL_INCLUDE = {
  teacher: {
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
    },
  },
  student: {
    include: {
      user: {
        select: {
          id: true,
          firstName: true,
          lastName: true,
          email: true,
          phone: true,
        },
      },
    },
  },
  createdBy: {
    select: {
      id: true,
      firstName: true,
      lastName: true,
      role: true,
    },
  },
};

export async function listFreeTrials(
  params: {
    status?: string;
    targetLanguage?: string;
    teacherId?: string;
    search?: string;
    from?: string;
    to?: string;
  },
  requester?: { userId: string; role: Role }
) {
  const where: any = {};

  // Teachers only see free trials assigned to them
  if (requester?.role === Role.TEACHER) {
    const teacher = await prisma.teacher.findUnique({ where: { userId: requester.userId } });
    if (!teacher) {
      return {
        trials: [],
        stats: { total: 0, scheduled: 0, completed: 0, converted: 0, noShow: 0, cancelled: 0, conversionRate: 0 },
      };
    }
    where.teacherId = teacher.id;
  } else if (params.teacherId && params.teacherId !== 'ALL') {
    where.teacherId = params.teacherId;
  }

  if (params.status && params.status !== 'ALL') {
    where.status = params.status as FreeTrialStatus;
  }

  if (params.targetLanguage && params.targetLanguage !== 'ALL') {
    where.targetLanguage = params.targetLanguage.toLowerCase();
  }

  if (params.search && params.search.trim()) {
    const q = params.search.trim();
    where.OR = [
      { studentName: { contains: q, mode: 'insensitive' } },
      { studentEmail: { contains: q, mode: 'insensitive' } },
      { studentPhone: { contains: q, mode: 'insensitive' } },
      { notes: { contains: q, mode: 'insensitive' } },
    ];
  }

  if (params.from || params.to) {
    where.scheduledAt = {};
    if (params.from) where.scheduledAt.gte = new Date(params.from);
    if (params.to) where.scheduledAt.lte = new Date(params.to);
  }

  const [trials, grouped] = await Promise.all([
    prisma.freeTrial.findMany({
      where,
      include: TRIAL_INCLUDE,
      orderBy: [{ scheduledAt: 'desc' }, { createdAt: 'desc' }],
      take: 200,
    }),
    prisma.freeTrial.groupBy({
      by: ['status'],
      where: requester?.role === Role.TEACHER ? { teacherId: where.teacherId } : undefined,
      _count: { _all: true },
    }),
  ]);

  const counts: Record<string, number> = {};
  let total = 0;
  for (const row of grouped) {
    counts[row.status] = row._count._all;
    total += row._count._all;
  }

  const scheduled = counts.SCHEDULED || 0;
  const completed = counts.COMPLETED || 0;
  const converted = counts.CONVERTED || 0;
  const noShow = counts.NO_SHOW || 0;
  const cancelled = counts.CANCELLED || 0;
  const finishedCount = completed + converted;
  const conversionRate =
    finishedCount > 0 ? Math.round((converted / finishedCount) * 100) : 0;

  return {
    trials,
    stats: {
      total,
      scheduled,
      completed,
      converted,
      noShow,
      cancelled,
      conversionRate,
    },
  };
}

export async function createFreeTrial(
  data: CreateFreeTrialInput,
  createdById: string,
  creatorRole?: Role
) {
  let studentName = data.studentName.trim();
  let studentEmail = data.studentEmail?.trim().toLowerCase() || null;
  let studentPhone = data.studentPhone.trim();
  let resolvedStudentId: string | null = data.studentId || null;

  // Parallelize student & teacher lookup when provided
  let meetingLink = data.meetingLink?.trim() || null;
  let teacherUserId: string | null = null;

  const [existingStudent, teacher] = await Promise.all([
    resolvedStudentId
      ? prisma.student.findFirst({
          where: { OR: [{ id: resolvedStudentId }, { userId: resolvedStudentId }] },
          include: {
            user: { select: { firstName: true, lastName: true, email: true, phone: true } },
          },
        })
      : Promise.resolve(null),
    data.teacherId
      ? prisma.teacher.findUnique({
          where: { id: data.teacherId },
          select: { id: true, userId: true, defaultZoomLink: true },
        })
      : Promise.resolve(null),
  ]);

  if (resolvedStudentId) {
    if (existingStudent) {
      resolvedStudentId = existingStudent.id;
      if (!studentName) {
        studentName = `${existingStudent.user.firstName} ${existingStudent.user.lastName}`.trim();
      }
      if (!studentEmail) studentEmail = existingStudent.user.email;
      if (!studentPhone) studentPhone = existingStudent.user.phone || '';
    } else {
      resolvedStudentId = null;
    }
  }

  if (teacher) {
    teacherUserId = teacher.userId;
    if (!meetingLink && teacher.defaultZoomLink) {
      meetingLink = teacher.defaultZoomLink;
    }
  }

  const defaultSource =
    creatorRole === Role.SALES
      ? 'SALES'
      : creatorRole === Role.CS
        ? 'CS'
        : 'ADMIN';

  const trial = await prisma.freeTrial.create({
    data: {
      studentName,
      studentEmail,
      studentPhone,
      nativeLanguage: data.nativeLanguage || 'ar',
      targetLanguage: (data.targetLanguage || 'en').toLowerCase(),
      levelEstimate: data.levelEstimate || null,
      studentId: resolvedStudentId,
      teacherId: data.teacherId || null,
      scheduledAt: new Date(data.scheduledAt),
      durationMinutes: Math.max(10, Math.min(120, Number(data.durationMinutes) || 25)),
      meetingLink,
      status: FreeTrialStatus.SCHEDULED,
      source: data.source || defaultSource,
      notes: data.notes?.trim() || null,
      createdById,
    },
    include: TRIAL_INCLUDE,
  });

  // Notify assigned teacher in-app
  if (teacherUserId) {
    try {
      await prisma.notification.create({
        data: {
          userId: teacherUserId,
          title: 'New Free Trial Assigned',
          body: `Free trial with ${studentName} (${trial.targetLanguage.toUpperCase()}) scheduled for ${new Date(
            trial.scheduledAt
          ).toLocaleString('en-GB', { timeZone: 'Asia/Jerusalem' })}.`,
          type: 'FREE_TRIAL_ASSIGNED',
          category: 'LESSON',
          priority: 'HIGH',
        },
      });
    } catch {
      // Non-fatal notification error
    }
  }

  await cacheInvalidatePrefix('analytics:');
  return trial;
}

export async function updateFreeTrial(id: string, data: UpdateFreeTrialInput) {
  const existing = await prisma.freeTrial.findUnique({ where: { id } });
  if (!existing) {
    throw { status: 404, message: 'Free trial booking not found' };
  }

  let meetingLink =
    data.meetingLink !== undefined ? data.meetingLink?.trim() || null : existing.meetingLink;

  // If teacher changed and meetingLink wasn't explicitly set, pull new teacher's zoom link
  if (data.teacherId && data.teacherId !== existing.teacherId && !data.meetingLink) {
    const teacher = await prisma.teacher.findUnique({
      where: { id: data.teacherId },
      select: { defaultZoomLink: true },
    });
    if (teacher?.defaultZoomLink) {
      meetingLink = teacher.defaultZoomLink;
    }
  }

  const updated = await prisma.freeTrial.update({
    where: { id },
    data: {
      studentName: data.studentName !== undefined ? data.studentName.trim() : existing.studentName,
      studentEmail:
        data.studentEmail !== undefined
          ? data.studentEmail?.trim().toLowerCase() || null
          : existing.studentEmail,
      studentPhone:
        data.studentPhone !== undefined ? data.studentPhone.trim() : existing.studentPhone,
      nativeLanguage:
        data.nativeLanguage !== undefined ? data.nativeLanguage : existing.nativeLanguage,
      targetLanguage:
        data.targetLanguage !== undefined
          ? data.targetLanguage.toLowerCase()
          : existing.targetLanguage,
      levelEstimate:
        data.levelEstimate !== undefined ? data.levelEstimate : existing.levelEstimate,
      teacherId: data.teacherId !== undefined ? data.teacherId || null : existing.teacherId,
      scheduledAt:
        data.scheduledAt !== undefined ? new Date(data.scheduledAt) : existing.scheduledAt,
      durationMinutes:
        data.durationMinutes !== undefined
          ? Math.max(10, Math.min(120, Number(data.durationMinutes) || 25))
          : existing.durationMinutes,
      meetingLink,
      status: data.status !== undefined ? data.status : existing.status,
      source: data.source !== undefined ? data.source : existing.source,
      notes: data.notes !== undefined ? data.notes?.trim() || null : existing.notes,
      teacherFeedback:
        data.teacherFeedback !== undefined
          ? data.teacherFeedback?.trim() || null
          : existing.teacherFeedback,
      convertedAt:
        data.status === FreeTrialStatus.CONVERTED && !existing.convertedAt
          ? new Date()
          : existing.convertedAt,
    },
    include: TRIAL_INCLUDE,
  });

  await cacheInvalidatePrefix('analytics:');
  return updated;
}

export async function updateFreeTrialStatus(
  id: string,
  status: FreeTrialStatus,
  teacherFeedback?: string
) {
  return updateFreeTrial(id, {
    status,
    ...(teacherFeedback !== undefined ? { teacherFeedback } : {}),
  });
}

export async function convertFreeTrialToStudent(id: string) {
  const trial = await prisma.freeTrial.findUnique({
    where: { id },
    include: { student: { include: { user: true } } },
  });

  if (!trial) {
    throw { status: 404, message: 'Free trial booking not found' };
  }

  // If already linked to a student, just mark CONVERTED
  if (trial.student) {
    const updated = await prisma.freeTrial.update({
      where: { id },
      data: {
        status: FreeTrialStatus.CONVERTED,
        convertedUserId: trial.student.userId,
        convertedAt: trial.convertedAt || new Date(),
      },
      include: TRIAL_INCLUDE,
    });
    return {
      success: true,
      alreadyExisted: true,
      trial: updated,
      user: trial.student.user,
    };
  }

  const email =
    trial.studentEmail?.trim().toLowerCase() ||
    `trial_${trial.studentPhone.replace(/[^0-9]/g, '') || Date.now()}@engrew.com`;

  let user = await prisma.user.findUnique({
    where: { email },
    include: { studentProfile: true },
  });

  let alreadyExisted = false;

  if (user) {
    alreadyExisted = true;
    if (!user.studentProfile) {
      await prisma.student.create({
        data: { userId: user.id, level: 'BEGINNER', totalPoints: 50 },
      });
      user = await prisma.user.findUnique({
        where: { id: user.id },
        include: { studentProfile: true },
      });
    }
  } else {
    const nameParts = trial.studentName.trim().split(/\s+/);
    const firstName = nameParts[0] || 'Student';
    const lastName = nameParts.slice(1).join(' ') || 'Engrew';
    const passwordHash = await hashPassword('Student@2026!');

    const levelMapping: Record<string, any> = {
      A1: 'BEGINNER',
      A2: 'ELEMENTARY',
      B1: 'INTERMEDIATE',
      B2: 'UPPER_INTERMEDIATE',
      C1: 'ADVANCED',
      C2: 'FLUENT',
    };
    const mappedLevel = (trial.levelEstimate && levelMapping[trial.levelEstimate]) || 'BEGINNER';
    const levelRecord = trial.levelEstimate
      ? await prisma.level.findFirst({ where: { code: trial.levelEstimate } })
      : null;

    user = await prisma.user.create({
      data: {
        email,
        firstName,
        lastName,
        phone: trial.studentPhone,
        passwordHash,
        role: Role.STUDENT,
        languagePref:
          trial.nativeLanguage === 'he'
            ? 'he'
            : trial.nativeLanguage === 'en'
              ? 'en'
              : 'ar',
        studentProfile: {
          create: {
            level: mappedLevel,
            levelId: levelRecord?.id || null,
            totalPoints: 50,
          },
        },
      },
      include: { studentProfile: true },
    });
  }

  const updated = await prisma.freeTrial.update({
    where: { id },
    data: {
      status: FreeTrialStatus.CONVERTED,
      studentId: user?.studentProfile?.id || null,
      convertedUserId: user?.id || null,
      convertedAt: new Date(),
    },
    include: TRIAL_INCLUDE,
  });

  await cacheInvalidatePrefix('analytics:');

  return {
    success: true,
    alreadyExisted,
    trial: updated,
    user: user
      ? {
          id: user.id,
          email: user.email,
          firstName: user.firstName,
          lastName: user.lastName,
        }
      : null,
  };
}

export async function deleteFreeTrial(id: string) {
  const existing = await prisma.freeTrial.findUnique({ where: { id } });
  if (!existing) {
    throw { status: 404, message: 'Free trial booking not found' };
  }
  await prisma.freeTrial.delete({ where: { id } });
  await cacheInvalidatePrefix('analytics:');
  return { success: true };
}
