import { prisma } from '../../config/database';
import { getCachedOrFetch, cacheInvalidatePrefix } from '../../lib/cache';
import { hashPassword } from '../../utils/password';
import { Role } from '@prisma/client';

export interface SubmitPlacementTestInput {
  assessmentId?: string;
  firstName: string;
  lastName: string;
  email: string;
  phone: string;
  nativeLanguage: 'he' | 'ar' | 'en';
  timeSpentSeconds?: number;
  answers: Array<{
    questionId: string;
    orderNumber: number;
    selectedOption: string; // 'A', 'B', 'C', 'D', 'DONT_KNOW'
  }>;
}

export interface UpsertAssessmentInput {
  slug?: string;
  title: string;
  titleHe?: string | null;
  titleAr?: string | null;
  description?: string | null;
  descriptionHe?: string | null;
  descriptionAr?: string | null;
  targetLanguage: string; // 'en' | 'he' | 'ar'
  durationMinutes?: number;
  maxMistakes?: number;
  isActive?: boolean;
  isDefault?: boolean;
  sortOrder?: number;
}

/**
 * Maps correct question count to CEFR language level (scales cleanly to any question count)
 */
export function calculateCEFRLevel(
  score: number,
  totalQuestions = 36
): 'A1' | 'A2' | 'B1' | 'B2' | 'C1' | 'C2' {
  if (totalQuestions <= 0) return 'A1';
  const ratio = score / totalQuestions;
  if (ratio >= 5 / 6) return 'C2';
  if (ratio >= 4 / 6) return 'C1';
  if (ratio >= 3 / 6) return 'B2';
  if (ratio >= 2 / 6) return 'B1';
  if (ratio >= 1 / 6) return 'A2';
  return 'A1';
}

function slugify(input: string): string {
  const base = input
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '');
  return base || `assessment-${Date.now()}`;
}

/**
 * Resolve an assessment by id or slug, falling back to default active assessment
 */
export async function resolveAssessment(assessmentIdOrSlug?: string) {
  if (assessmentIdOrSlug && assessmentIdOrSlug.trim()) {
    const key = assessmentIdOrSlug.trim();
    const found = await prisma.placementAssessment.findFirst({
      where: {
        OR: [{ id: key }, { slug: key }],
      },
    });
    if (found) return found;
  }

  const defaultAssessment = await prisma.placementAssessment.findFirst({
    where: { isDefault: true, isActive: true },
    orderBy: { sortOrder: 'asc' },
  });
  if (defaultAssessment) return defaultAssessment;

  return prisma.placementAssessment.findFirst({
    where: { isActive: true },
    orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
  });
}

/**
 * Public: List active placement assessments with question counts
 */
export async function listPublicAssessments() {
  return getCachedOrFetch('placement-test:assessments:public', 300, async () => {
    const assessments = await prisma.placementAssessment.findMany({
      where: { isActive: true },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
      include: {
        _count: {
          select: {
            questions: { where: { isActive: true } },
          },
        },
      },
    });

    return assessments.map((a) => ({
      id: a.id,
      slug: a.slug,
      title: a.title,
      titleHe: a.titleHe,
      titleAr: a.titleAr,
      description: a.description,
      descriptionHe: a.descriptionHe,
      descriptionAr: a.descriptionAr,
      targetLanguage: a.targetLanguage,
      durationMinutes: a.durationMinutes,
      maxMistakes: a.maxMistakes,
      isDefault: a.isDefault,
      sortOrder: a.sortOrder,
      questionCount: a._count.questions,
    }));
  });
}

/**
 * Public: Get active questions for a specific assessment (or default English assessment)
 */
export async function getPublicPlacementQuestions(assessmentIdOrSlug?: string) {
  const cacheKey = `placement-test:questions:public:${assessmentIdOrSlug?.trim() || 'default'}`;
  return getCachedOrFetch(cacheKey, 300, async () => {
    const assessment = await resolveAssessment(assessmentIdOrSlug);

    const where: any = { isActive: true };
    if (assessment) {
      where.assessmentId = assessment.id;
    }

    const questions = await prisma.placementTestQuestion.findMany({
      where,
      orderBy: { orderNumber: 'asc' },
      select: {
        id: true,
        assessmentId: true,
        orderNumber: true,
        questionText: true,
        questionTextHe: true,
        questionTextAr: true,
        optionA: true,
        optionAHe: true,
        optionAAr: true,
        optionB: true,
        optionBHe: true,
        optionBAr: true,
        optionC: true,
        optionCHe: true,
        optionCAr: true,
        optionD: true,
        optionDHe: true,
        optionDAr: true,
        level: true,
        explanation: true,
        explanationHe: true,
        explanationAr: true,
      },
    });

    return {
      assessment: assessment
        ? {
            id: assessment.id,
            slug: assessment.slug,
            title: assessment.title,
            titleHe: assessment.titleHe,
            titleAr: assessment.titleAr,
            description: assessment.description,
            descriptionHe: assessment.descriptionHe,
            descriptionAr: assessment.descriptionAr,
            targetLanguage: assessment.targetLanguage,
            durationMinutes: assessment.durationMinutes,
            maxMistakes: assessment.maxMistakes,
            isDefault: assessment.isDefault,
            questionCount: questions.length,
          }
        : null,
      questions,
      total: questions.length,
    };
  });
}

/**
 * Public: Check if email or phone has already taken this specific placement assessment
 */
export async function checkTestEligibility(
  email: string,
  phone: string,
  assessmentIdOrSlug?: string
) {
  const normalizedEmail = email.toLowerCase().trim();
  const normalizedPhone = phone.trim().replace(/\s+/g, '');

  const assessment = await resolveAssessment(assessmentIdOrSlug);

  const where: any = {
    OR: [{ email: normalizedEmail }, { phone: normalizedPhone }],
    status: { not: 'RETAKE_ALLOWED' },
  };
  if (assessment) {
    where.assessmentId = assessment.id;
  }

  const existing = await prisma.placementTestSubmission.findFirst({
    where,
    orderBy: { createdAt: 'desc' },
    include: {
      assessment: {
        select: {
          id: true,
          slug: true,
          title: true,
          titleHe: true,
          titleAr: true,
          targetLanguage: true,
        },
      },
    },
  });

  if (existing) {
    return {
      eligible: false,
      message: 'You have already taken this placement test.',
      submission: {
        id: existing.id,
        assessmentId: existing.assessmentId,
        targetLanguage: existing.targetLanguage,
        assessment: existing.assessment,
        firstName: existing.firstName,
        lastName: existing.lastName,
        score: existing.score,
        totalQuestions: existing.totalQuestions,
        evaluatedLevel: existing.evaluatedLevel,
        createdAt: existing.createdAt,
      },
    };
  }

  return { eligible: true };
}

/**
 * Public: Check a single question answer (used for live max-mistakes stop tracking)
 */
export async function checkPlacementAnswer(input: {
  questionId?: string;
  orderNumber?: number;
  selectedOption: string;
  assessmentId?: string;
}) {
  let q = null;

  if (input.questionId) {
    q = await prisma.placementTestQuestion.findUnique({
      where: { id: input.questionId },
    });
  }

  if (!q && input.orderNumber !== undefined) {
    const assessment = await resolveAssessment(input.assessmentId);
    q = await prisma.placementTestQuestion.findFirst({
      where: {
        isActive: true,
        orderNumber: input.orderNumber,
        ...(assessment ? { assessmentId: assessment.id } : {}),
      },
    });
  }

  if (!q) {
    throw { status: 404, message: 'Placement test question not found' };
  }

  const isDontKnow =
    input.selectedOption === 'DONT_KNOW' || input.selectedOption === "I don't know";
  const isCorrect =
    !isDontKnow &&
    input.selectedOption.trim().toUpperCase() === q.correctOption.toUpperCase();
  const isMistake = !isCorrect;

  return {
    questionId: q.id,
    orderNumber: q.orderNumber,
    isCorrect,
    isDontKnow,
    isMistake,
    correctOption: q.correctOption,
    explanation: q.explanation,
    explanationHe: q.explanationHe,
    explanationAr: q.explanationAr,
  };
}

/**
 * Public: Process exam submission, evaluate answers, calculate CEFR level
 */
export async function submitPlacementTest(
  data: SubmitPlacementTestInput,
  meta?: { ipAddress?: string; userAgent?: string }
) {
  const normalizedEmail = data.email.toLowerCase().trim();
  const normalizedPhone = data.phone.trim().replace(/\s+/g, '');

  const assessment = await resolveAssessment(data.assessmentId);
  const maxMistakes = assessment?.maxMistakes ?? 4;

  // 1. Enforce single attempt per assessment
  const eligibility = await checkTestEligibility(
    normalizedEmail,
    normalizedPhone,
    assessment?.id
  );
  if (!eligibility.eligible) {
    throw {
      status: 400,
      message:
        'You have already completed this placement test. Each candidate can take the exam once.',
      previousSubmission: eligibility.submission,
    };
  }

  // 2. Fetch all active questions for this assessment to grade
  const questions = await prisma.placementTestQuestion.findMany({
    where: {
      isActive: true,
      ...(assessment ? { assessmentId: assessment.id } : {}),
    },
    orderBy: { orderNumber: 'asc' },
  });

  const questionMap = new Map(questions.map((q) => [q.id, q]));

  let score = 0;
  let wrongCount = 0;
  let stoppedEarly = false;
  const gradedAnswers: any[] = [];

  for (const ans of data.answers) {
    const q =
      questionMap.get(ans.questionId) ||
      questions.find((x) => x.orderNumber === ans.orderNumber);
    if (!q) continue;

    const isDontKnow =
      ans.selectedOption === 'DONT_KNOW' || ans.selectedOption === "I don't know";
    const isCorrect =
      !isDontKnow &&
      ans.selectedOption.trim().toUpperCase() === q.correctOption.toUpperCase();
    const isWrong = !isCorrect;

    if (isCorrect) {
      score += 1;
    } else if (isWrong) {
      wrongCount += 1;
    }

    gradedAnswers.push({
      questionId: q.id,
      orderNumber: q.orderNumber,
      questionText: q.questionText,
      selectedOption: ans.selectedOption,
      correctOption: q.correctOption,
      isCorrect,
      isDontKnow,
      level: q.level,
      explanation: q.explanation,
    });

    // Early stop rule based on assessment.maxMistakes
    if (maxMistakes > 0 && wrongCount >= maxMistakes) {
      stoppedEarly = true;
      break;
    }
  }

  const totalQuestions = questions.length || 36;
  const evaluatedLevel = calculateCEFRLevel(score, totalQuestions);
  const targetLanguage = assessment?.targetLanguage || 'en';

  // 3. Persist submission
  const submission = await prisma.placementTestSubmission.create({
    data: {
      assessmentId: assessment?.id ?? null,
      targetLanguage,
      firstName: data.firstName.trim(),
      lastName: data.lastName.trim(),
      email: normalizedEmail,
      phone: normalizedPhone,
      nativeLanguage: data.nativeLanguage || 'he',
      score,
      totalQuestions,
      wrongCount,
      stoppedEarly,
      evaluatedLevel,
      timeSpentSeconds:
        data.timeSpentSeconds !== undefined
          ? Math.max(0, Math.round(data.timeSpentSeconds))
          : null,
      answers: gradedAnswers,
      status: 'COMPLETED',
      ipAddress: meta?.ipAddress,
      userAgent: meta?.userAgent,
    },
  });

  await cacheInvalidatePrefix('analytics:');

  return {
    submissionId: submission.id,
    assessmentId: assessment?.id ?? null,
    targetLanguage,
    assessment: assessment
      ? {
          id: assessment.id,
          slug: assessment.slug,
          title: assessment.title,
          titleHe: assessment.titleHe,
          titleAr: assessment.titleAr,
          targetLanguage: assessment.targetLanguage,
        }
      : null,
    firstName: submission.firstName,
    lastName: submission.lastName,
    score,
    totalQuestions,
    answeredCount: gradedAnswers.length,
    evaluatedLevel,
    wrongCount,
    stoppedEarly,
    createdAt: submission.createdAt,
  };
}

/**
 * Admin: List all assessments with question & submission counts
 */
export async function listAdminAssessments() {
  const assessments = await prisma.placementAssessment.findMany({
    orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
    include: {
      _count: {
        select: {
          questions: true,
          submissions: true,
        },
      },
    },
  });

  return assessments.map((a) => ({
    ...a,
    questionCount: a._count.questions,
    submissionCount: a._count.submissions,
  }));
}

/**
 * Admin: Create a new placement assessment
 */
export async function createPlacementAssessment(data: UpsertAssessmentInput) {
  let slug = slugify(data.slug || data.title);
  const existingSlug = await prisma.placementAssessment.findUnique({ where: { slug } });
  if (existingSlug) {
    slug = `${slug}-${Date.now().toString().slice(-4)}`;
  }

  if (data.isDefault) {
    await prisma.placementAssessment.updateMany({
      where: { isDefault: true },
      data: { isDefault: false },
    });
  }

  const count = await prisma.placementAssessment.count();

  const created = await prisma.placementAssessment.create({
    data: {
      slug,
      title: data.title.trim(),
      titleHe: data.titleHe?.trim() || null,
      titleAr: data.titleAr?.trim() || null,
      description: data.description?.trim() || null,
      descriptionHe: data.descriptionHe?.trim() || null,
      descriptionAr: data.descriptionAr?.trim() || null,
      targetLanguage: (data.targetLanguage || 'en').toLowerCase(),
      durationMinutes: Math.max(5, Math.min(180, Number(data.durationMinutes) || 20)),
      maxMistakes: Math.max(1, Math.min(50, Number(data.maxMistakes) || 4)),
      isActive: data.isActive ?? true,
      isDefault: data.isDefault ?? false,
      sortOrder: data.sortOrder ?? count + 1,
    },
    include: {
      _count: {
        select: {
          questions: true,
          submissions: true,
        },
      },
    },
  });

  await cacheInvalidatePrefix('placement-test:');

  return {
    ...created,
    questionCount: created._count.questions,
    submissionCount: created._count.submissions,
  };
}

/**
 * Admin: Update an existing placement assessment
 */
export async function updatePlacementAssessment(
  id: string,
  data: Partial<UpsertAssessmentInput>
) {
  const existing = await prisma.placementAssessment.findUnique({ where: { id } });
  if (!existing) {
    throw { status: 404, message: 'Placement assessment not found' };
  }

  if (data.isDefault) {
    await prisma.placementAssessment.updateMany({
      where: { id: { not: id }, isDefault: true },
      data: { isDefault: false },
    });
  }

  let nextSlug = existing.slug;
  if (data.slug && data.slug.trim() && data.slug.trim() !== existing.slug) {
    const candidate = slugify(data.slug);
    const collision = await prisma.placementAssessment.findFirst({
      where: { slug: candidate, id: { not: id } },
    });
    if (collision) {
      throw { status: 400, message: 'An assessment with this URL slug already exists' };
    }
    nextSlug = candidate;
  }

  const updated = await prisma.placementAssessment.update({
    where: { id },
    data: {
      slug: nextSlug,
      title: data.title !== undefined ? data.title.trim() : existing.title,
      titleHe: data.titleHe !== undefined ? data.titleHe?.trim() || null : existing.titleHe,
      titleAr: data.titleAr !== undefined ? data.titleAr?.trim() || null : existing.titleAr,
      description:
        data.description !== undefined ? data.description?.trim() || null : existing.description,
      descriptionHe:
        data.descriptionHe !== undefined
          ? data.descriptionHe?.trim() || null
          : existing.descriptionHe,
      descriptionAr:
        data.descriptionAr !== undefined
          ? data.descriptionAr?.trim() || null
          : existing.descriptionAr,
      targetLanguage:
        data.targetLanguage !== undefined
          ? data.targetLanguage.toLowerCase()
          : existing.targetLanguage,
      durationMinutes:
        data.durationMinutes !== undefined
          ? Math.max(5, Math.min(180, Number(data.durationMinutes) || 20))
          : existing.durationMinutes,
      maxMistakes:
        data.maxMistakes !== undefined
          ? Math.max(1, Math.min(50, Number(data.maxMistakes) || 4))
          : existing.maxMistakes,
      isActive: data.isActive !== undefined ? data.isActive : existing.isActive,
      isDefault: data.isDefault !== undefined ? data.isDefault : existing.isDefault,
      sortOrder: data.sortOrder !== undefined ? Number(data.sortOrder) : existing.sortOrder,
    },
    include: {
      _count: {
        select: {
          questions: true,
          submissions: true,
        },
      },
    },
  });

  await cacheInvalidatePrefix('placement-test:');

  return {
    ...updated,
    questionCount: updated._count.questions,
    submissionCount: updated._count.submissions,
  };
}

/**
 * Admin: Delete a placement assessment (detaches submissions so history is preserved, deletes its questions)
 */
export async function deletePlacementAssessment(id: string) {
  const existing = await prisma.placementAssessment.findUnique({ where: { id } });
  if (!existing) {
    throw { status: 404, message: 'Placement assessment not found' };
  }

  await prisma.$transaction([
    prisma.placementTestSubmission.updateMany({
      where: { assessmentId: id },
      data: { assessmentId: null },
    }),
    prisma.placementTestQuestion.deleteMany({
      where: { assessmentId: id },
    }),
    prisma.placementAssessment.delete({
      where: { id },
    }),
  ]);

  await cacheInvalidatePrefix('placement-test:');
  return { success: true };
}

/**
 * Admin: List all submissions with filtering & pagination
 */
export async function listSubmissions(params: {
  page?: number;
  limit?: number;
  search?: string;
  level?: string;
  status?: string;
  assessmentId?: string;
}) {
  const page = Math.max(1, Number(params.page) || 1);
  const limit = Math.min(100, Math.max(1, Number(params.limit) || 20));
  const skip = (page - 1) * limit;

  const where: any = {};

  if (params.search) {
    const s = params.search.trim();
    where.OR = [
      { firstName: { contains: s, mode: 'insensitive' } },
      { lastName: { contains: s, mode: 'insensitive' } },
      { email: { contains: s, mode: 'insensitive' } },
      { phone: { contains: s, mode: 'insensitive' } },
    ];
  }

  if (params.level && params.level !== 'ALL') {
    where.evaluatedLevel = params.level;
  }

  if (params.status && params.status !== 'ALL') {
    where.status = params.status;
  }

  if (params.assessmentId && params.assessmentId !== 'ALL') {
    where.assessmentId = params.assessmentId;
  }

  const [total, submissions] = await Promise.all([
    prisma.placementTestSubmission.count({ where }),
    prisma.placementTestSubmission.findMany({
      where,
      skip,
      take: limit,
      orderBy: { createdAt: 'desc' },
      include: {
        assessment: {
          select: {
            id: true,
            slug: true,
            title: true,
            titleHe: true,
            titleAr: true,
            targetLanguage: true,
          },
        },
      },
    }),
  ]);

  return {
    submissions,
    pagination: {
      page,
      limit,
      total,
      totalPages: Math.ceil(total / limit),
    },
  };
}

/**
 * Admin: Get single submission details
 */
export async function getSubmissionById(id: string) {
  const submission = await prisma.placementTestSubmission.findUnique({
    where: { id },
    include: {
      assessment: {
        select: {
          id: true,
          slug: true,
          title: true,
          titleHe: true,
          titleAr: true,
          targetLanguage: true,
        },
      },
    },
  });
  if (!submission) {
    throw { status: 404, message: 'Placement test submission not found' };
  }
  return submission;
}

/**
 * Admin: Allow candidate to retake the test
 */
export async function allowCandidateRetake(id: string) {
  const submission = await prisma.placementTestSubmission.findUnique({
    where: { id },
  });
  if (!submission) {
    throw { status: 404, message: 'Submission not found' };
  }

  const updated = await prisma.placementTestSubmission.update({
    where: { id },
    data: {
      status: 'RETAKE_ALLOWED',
      notes: `Retake authorized by administrator on ${new Date().toISOString()}`,
    },
  });

  return updated;
}

/**
 * Admin: Convert placement test candidate directly to student
 */
export async function convertSubmissionToStudent(id: string) {
  const submission = await prisma.placementTestSubmission.findUnique({
    where: { id },
  });
  if (!submission) {
    throw { status: 404, message: 'Submission not found' };
  }

  if (submission.convertedToStudent && submission.convertedStudentId) {
    return {
      message: 'Candidate has already been converted to student',
      studentId: submission.convertedStudentId,
    };
  }

  let existingUser = await prisma.user.findUnique({
    where: { email: submission.email },
    include: { studentProfile: true },
  });

  let targetUserId = existingUser?.id;

  if (!existingUser) {
    const rawPass = 'Student@2026!';
    const passwordHash = await hashPassword(rawPass);

    const levelMapping: Record<string, any> = {
      A1: 'BEGINNER',
      A2: 'ELEMENTARY',
      B1: 'INTERMEDIATE',
      B2: 'UPPER_INTERMEDIATE',
      C1: 'ADVANCED',
      C2: 'FLUENT',
    };
    const mappedLevel = levelMapping[submission.evaluatedLevel] || 'BEGINNER';

    const levelRecord = await prisma.level.findFirst({
      where: { code: submission.evaluatedLevel },
    });

    const newUser = await prisma.user.create({
      data: {
        email: submission.email,
        firstName: submission.firstName,
        lastName: submission.lastName,
        phone: submission.phone,
        passwordHash,
        role: Role.STUDENT,
        languagePref:
          submission.nativeLanguage === 'ar'
            ? 'ar'
            : submission.nativeLanguage === 'he'
              ? 'he'
              : 'en',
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

    targetUserId = newUser.id;
    existingUser = newUser;
  }

  await prisma.placementTestSubmission.update({
    where: { id },
    data: {
      convertedToStudent: true,
      convertedStudentId: targetUserId,
    },
  });

  await cacheInvalidatePrefix('analytics:');

  return {
    success: true,
    user: {
      id: targetUserId,
      email: existingUser.email,
      firstName: existingUser.firstName,
      lastName: existingUser.lastName,
      role: existingUser.role,
      level: submission.evaluatedLevel,
    },
  };
}

/**
 * Admin: Get question bank for placement test (optionally filtered by assessmentId)
 */
export async function getAdminPlacementQuestions(assessmentId?: string) {
  const cacheKey = `placement-test:questions:admin:${assessmentId || 'all'}`;
  return getCachedOrFetch(cacheKey, 300, async () => {
    return prisma.placementTestQuestion.findMany({
      where: assessmentId ? { assessmentId } : undefined,
      orderBy: [{ orderNumber: 'asc' }, { createdAt: 'asc' }],
    });
  });
}

/**
 * Admin: Create or update question
 */
export async function savePlacementQuestion(data: {
  id?: string;
  assessmentId?: string;
  orderNumber: number;
  questionText: string;
  questionTextHe?: string;
  questionTextAr?: string;
  optionA: string;
  optionAHe?: string;
  optionAAr?: string;
  optionB: string;
  optionBHe?: string;
  optionBAr?: string;
  optionC: string;
  optionCHe?: string;
  optionCAr?: string;
  optionD: string;
  optionDHe?: string;
  optionDAr?: string;
  correctOption: string;
  level: string;
  explanation?: string;
  explanationHe?: string;
  explanationAr?: string;
  isActive?: boolean;
}) {
  let targetAssessmentId = data.assessmentId;
  if (!data.id && !targetAssessmentId) {
    const def = await resolveAssessment();
    targetAssessmentId = def?.id;
  }

  const payload: any = {
    orderNumber: Number(data.orderNumber) || 1,
    questionText: data.questionText,
    questionTextHe: data.questionTextHe ?? null,
    questionTextAr: data.questionTextAr ?? null,
    optionA: data.optionA,
    optionAHe: data.optionAHe ?? null,
    optionAAr: data.optionAAr ?? null,
    optionB: data.optionB,
    optionBHe: data.optionBHe ?? null,
    optionBAr: data.optionBAr ?? null,
    optionC: data.optionC,
    optionCHe: data.optionCHe ?? null,
    optionCAr: data.optionCAr ?? null,
    optionD: data.optionD,
    optionDHe: data.optionDHe ?? null,
    optionDAr: data.optionDAr ?? null,
    correctOption: data.correctOption.toUpperCase(),
    level: data.level,
    explanation: data.explanation ?? null,
    explanationHe: data.explanationHe ?? null,
    explanationAr: data.explanationAr ?? null,
    isActive: data.isActive ?? true,
  };

  if (targetAssessmentId) {
    payload.assessmentId = targetAssessmentId;
  }

  const result = data.id
    ? await prisma.placementTestQuestion.update({
        where: { id: data.id },
        data: payload,
      })
    : await prisma.placementTestQuestion.create({
        data: payload,
      });

  await cacheInvalidatePrefix('placement-test:');
  return result;
}

/**
 * Admin: Delete question
 */
export async function deletePlacementQuestion(id: string) {
  const result = await prisma.placementTestQuestion.delete({
    where: { id },
  });
  await cacheInvalidatePrefix('placement-test:');
  return result;
}
