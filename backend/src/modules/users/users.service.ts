import { prisma } from '../../config/database';
import { hashPassword } from '../../utils/password';
import { Role, HebrewLevel, LanguagePref, PaymentStatus } from '@prisma/client';
import { logAuditEvent } from '../../utils/audit';
import { generateAccessToken, generateRefreshToken } from '../../utils/jwt';
import { invalidateRolePermissionCache } from '../../middleware/permission';
import { invalidateUserAuthCache } from '../../middleware/auth';
import { cacheInvalidatePrefix } from '../../lib/cache';
import { assignPackageToStudent } from '../packages/packages.service';
import { processAndSaveWebP } from '../../utils/imageProcessor';
import crypto from 'crypto';

export async function listUsers(filters: {
  role?: Role;
  search?: string;
  isActive?: boolean;
}) {
  const where: any = {};
  if (filters.role) where.role = filters.role;
  if (filters.isActive !== undefined) where.isActive = filters.isActive;
  if (filters.search) {
    const q = filters.search.trim();
    where.OR = [
      { firstName: { contains: q, mode: 'insensitive' } },
      { lastName: { contains: q, mode: 'insensitive' } },
      { email: { contains: q, mode: 'insensitive' } },
      { phone: { contains: q, mode: 'insensitive' } },
      { parent: { email: { contains: q, mode: 'insensitive' } } },
      { parent: { phone: { contains: q, mode: 'insensitive' } } },
      { parent: { firstName: { contains: q, mode: 'insensitive' } } },
      { parent: { lastName: { contains: q, mode: 'insensitive' } } },
      { children: { some: { email: { contains: q, mode: 'insensitive' } } } },
      { children: { some: { phone: { contains: q, mode: 'insensitive' } } } },
      { children: { some: { firstName: { contains: q, mode: 'insensitive' } } } },
      { children: { some: { lastName: { contains: q, mode: 'insensitive' } } } },
    ];
  }

  const users = await prisma.user.findMany({
    where,
    orderBy: { createdAt: 'desc' },
    take: 250,
    select: {
      id: true,
      email: true,
      phone: true,
      firstName: true,
      lastName: true,
      role: true,
      parentId: true,
      isParent: true,
      familyRole: true,
      parent: {
        select: {
          id: true,
          firstName: true,
          lastName: true,
          email: true,
          phone: true,
        },
      },
      children: {
        select: {
          id: true,
          firstName: true,
          lastName: true,
          email: true,
          phone: true,
          role: true,
          studentProfile: {
            select: {
              id: true,
              level: true,
              levelModel: true,
              totalPoints: true,
              lastLessonAt: true,
              packages: {
                include: { package: true },
                orderBy: { createdAt: 'desc' },
                take: 5,
              },
              payments: {
                orderBy: { createdAt: 'desc' },
                take: 3,
              },
              lessons: {
                where: { status: 'SCHEDULED' },
                orderBy: { scheduledAt: 'asc' },
                take: 1,
                include: {
                  teacher: {
                    include: {
                      user: {
                        select: {
                          id: true,
                          firstName: true,
                          lastName: true,
                          avatarUrl: true,
                        },
                      },
                    },
                  },
                },
              },
              sessionBalances: {
                include: { sessionType: true },
              },
            },
          },
        },
      },
      _count: {
        select: { children: true },
      },
      languagePref: true,
      nativeLanguageId: true,
      learningLanguageId: true,
      nativeLanguage: true,
      learningLanguage: true,
      roleDefinition: true,
      avatarUrl: true,
      isActive: true,
      mustChangePw: true,
      createdAt: true,
      studentProfile: {
        select: {
          id: true,
          levelId: true,
          levelModel: true,
          level: true,
          totalPoints: true,
          streakDays: true,
          lastLessonAt: true,
          learningTracks: {
            include: {
              language: { select: { id: true, code: true, labelEn: true, labelNative: true, flagEmoji: true } },
              level: { select: { id: true, code: true, labelEn: true, labelHe: true, color: true } },
            },
            orderBy: { createdAt: 'asc' },
          },
          packages: {
            include: { package: true },
            orderBy: { createdAt: 'desc' },
            take: 5,
          },
          payments: {
            orderBy: { createdAt: 'desc' },
            take: 3,
          },
          lessons: {
            where: { status: 'SCHEDULED' },
            orderBy: { scheduledAt: 'asc' },
            take: 1,
            include: {
              teacher: {
                include: {
                  user: {
                    select: {
                      id: true,
                      firstName: true,
                      lastName: true,
                      avatarUrl: true,
                    },
                  },
                },
              },
            },
          },
          sessionBalances: {
            include: { sessionType: true },
          },
        },
      },
      teacherProfile: {
        select: {
          id: true,
          specialties: true,
          ratingAvg: true,
          ratingCount: true,
        },
      },
    },
  });

  return users;
}

/**
 * Creates user with Native Language and Language To Learn selections, with full Family / Child support
 */
export async function createUser(data: {
  email?: string;
  password?: string;
  firstName: string;
  lastName: string;
  phone?: string;
  role?: Role;
  roleDefinitionId?: string;
  languagePref?: 'en' | 'he' | 'ar';
  nativeLanguageId?: string;
  learningLanguageId?: string;
  levelId?: string;
  level?: HebrewLevel;
  packageId?: string;
  paymentScreenshotUrl?: string;
  paymentScreenshotOriginalName?: string;
  paymentNotes?: string;
  bio?: string;
  specialties?: string[];
  createdById: string;
  parentId?: string;
  isParent?: boolean;
  familyRole?: string;
}) {
  let parentUser = null;
  if (data.parentId) {
    parentUser = await prisma.user.findUnique({
      where: { id: data.parentId },
      include: { studentProfile: true },
    });
    if (!parentUser) {
      throw { status: 404, message: 'Parent user not found' };
    }
  }

  // Resolve email: if missing and parent exists, auto-generate child email alias
  let resolvedEmail = (data.email || '').trim().toLowerCase();
  if (!resolvedEmail && parentUser) {
    const [local, domain] = parentUser.email.split('@');
    const childTag = data.firstName.toLowerCase().replace(/[^a-z0-9]/g, '') || String(Date.now()).slice(-4);
    resolvedEmail = `${local}+${childTag}@${domain || 'engrew.com'}`;
  }

  if (!resolvedEmail) {
    throw { status: 400, message: 'Email address is required' };
  }

  const existing = await prisma.user.findUnique({
    where: { email: resolvedEmail },
  });
  if (existing) {
    throw {
      status: 409,
      message: `User with email "${resolvedEmail}" already exists. Please choose a different email address.`,
    };
  }

  const resolvedPassword =
    data.password ||
    (process.env.NODE_ENV === 'production'
      ? crypto.randomBytes(16).toString('hex') + 'A1!'
      : 'Password123!');
  const passwordHash = await hashPassword(resolvedPassword);

  // Phone: if missing and parent exists, inherit parent phone with child tag or raw phone
  const resolvedPhone = data.phone?.trim() || (parentUser?.phone ? `${parentUser.phone}+${data.firstName}` : undefined);

  // Link to RoleDefinition
  let roleDef = null;
  if (data.roleDefinitionId) {
    roleDef = await prisma.roleDefinition.findUnique({
      where: { id: data.roleDefinitionId },
    });
  }

  let resolvedRole: Role = data.role || (data.parentId ? Role.STUDENT : Role.STUDENT);
  if (roleDef && Object.values(Role).includes(roleDef.name as any)) {
    resolvedRole = roleDef.name as Role;
  }

  if (!roleDef && resolvedRole) {
    roleDef = await prisma.roleDefinition.findFirst({
      where: { name: resolvedRole },
    });
  }

  // Resolve and synchronize dynamic Hebrew Proficiency Level (Level model)
  let resolvedLevelId: string | null = null;
  let resolvedLevelEnum: HebrewLevel = data.level || HebrewLevel.BEGINNER;

  if (resolvedRole === Role.STUDENT) {
    if (data.levelId) {
      const lvlRecord = await prisma.level.findUnique({ where: { id: data.levelId } });
      if (lvlRecord) {
        resolvedLevelId = lvlRecord.id;
        if (Object.values(HebrewLevel).includes(lvlRecord.code as any)) {
          resolvedLevelEnum = lvlRecord.code as HebrewLevel;
        }
      }
    } else if (data.level) {
      const lvlRecord = await prisma.level.findFirst({ where: { code: data.level } });
      if (lvlRecord) {
        resolvedLevelId = lvlRecord.id;
      }
    } else {
      const defaultLevel = await prisma.level.findFirst({
        where: { isActive: true },
        orderBy: { sortOrder: 'asc' },
      });
      if (defaultLevel) {
        resolvedLevelId = defaultLevel.id;
        if (Object.values(HebrewLevel).includes(defaultLevel.code as any)) {
          resolvedLevelEnum = defaultLevel.code as HebrewLevel;
        }
      }
    }
  }

  // Ensure parent is flagged as parent if this is a child
  if (parentUser && (!parentUser.isParent || parentUser.familyRole !== 'PARENT')) {
    await prisma.user.update({
      where: { id: parentUser.id },
      data: { isParent: true, familyRole: parentUser.familyRole || 'PARENT' },
    });
  }

  const user = await prisma.user.create({
    data: {
      email: resolvedEmail,
      phone: resolvedPhone,
      passwordHash,
      firstName: data.firstName,
      lastName: data.lastName,
      role: resolvedRole,
      roleDefinitionId: roleDef?.id || null,
      languagePref: (data.languagePref as LanguagePref) || parentUser?.languagePref || 'en',
      nativeLanguageId: resolvedRole === Role.STUDENT ? (data.nativeLanguageId || parentUser?.nativeLanguageId || null) : null,
      learningLanguageId: resolvedRole === Role.STUDENT ? (data.learningLanguageId || parentUser?.learningLanguageId || null) : null,
      createdById: data.createdById,
      parentId: parentUser?.id || data.parentId || null,
      isParent: data.isParent ?? false,
      familyRole: data.familyRole || (parentUser ? 'CHILD' : data.isParent ? 'PARENT' : null),
      mustChangePw: true,
      notificationPreference: {
        create: {
          reminder24hEnabled: true,
          reminder1hEnabled: true,
        },
      },
      ...(resolvedRole === Role.STUDENT && {
        studentProfile: {
          create: {
            levelId: resolvedLevelId,
            level: resolvedLevelEnum,
          },
        },
      }),
      ...(resolvedRole === Role.TEACHER && {
        teacherProfile: {
          create: {
            bio: data.bio || '',
            specialties: data.specialties || ['Conversational Hebrew', 'Grammar'],
          },
        },
      }),
    },
    include: {
      studentProfile: {
        include: {
          levelModel: true,
        },
      },
      teacherProfile: true,
      nativeLanguage: true,
      learningLanguage: true,
      roleDefinition: true,
      parent: true,
      children: true,
    },
  });

  // Assign initial package if specified for student
  if (data.packageId && user.studentProfile) {
    try {
      let finalScreenshotUrl = data.paymentScreenshotUrl;
      // If paymentScreenshotUrl was provided as a non-webp base64 data URL, compress it into WebP
      if (finalScreenshotUrl && finalScreenshotUrl.startsWith('data:image/') && !finalScreenshotUrl.startsWith('data:image/webp;base64,')) {
        try {
          const base64Data = finalScreenshotUrl.replace(/^data:image\/[^;]+;base64,/, '');
          const buffer = Buffer.from(base64Data, 'base64');
          const { relativePath } = await processAndSaveWebP(buffer, 'payments', 80);
          finalScreenshotUrl = relativePath;
        } catch (imgErr) {
          console.error('Failed to process payment screenshot base64:', imgErr);
        }
      }

      await assignPackageToStudent({
        packageId: data.packageId,
        studentId: user.studentProfile.id,
        assignedById: data.createdById,
        startDate: new Date(),
      });

      // If a payment screenshot was provided, record the payment proof in Payment table
      if (finalScreenshotUrl) {
        await prisma.payment.create({
          data: {
            studentId: user.studentProfile.id,
            packageId: data.packageId,
            createdById: data.createdById,
            screenshotUrl: finalScreenshotUrl,
            screenshotOriginalName: data.paymentScreenshotOriginalName || 'payment_receipt.webp',
            notes: data.paymentNotes || 'Payment proof attached during account creation',
            status: PaymentStatus.APPROVED,
            approvedById: data.createdById,
            approvedAt: new Date(),
          },
        });
      }
    } catch (err) {
      console.error('Failed to assign initial package to student:', err);
    }
  }

  await logAuditEvent({
    userId: data.createdById,
    action: data.parentId ? 'CHILD_USER_CREATED' : 'USER_CREATED',
    entityType: 'User',
    entityId: user.id,
    metaJson: {
      email: user.email,
      phone: user.phone,
      role: user.role,
      parentId: user.parentId,
      familyRole: user.familyRole,
      packageId: data.packageId,
    },
  });

  const { passwordHash: _, ...safeUser } = user;
  return safeUser;
}

export async function getUserById(id: string) {
  const user = await prisma.user.findUnique({
    where: { id },
    include: {
      nativeLanguage: true,
      learningLanguage: true,
      notificationPreference: true,
      studentProfile: {
        include: {
          levelModel: true,
          sessionBalances: { include: { sessionType: true } },
          packages: { include: { package: true } },
          lessons: { take: 10, orderBy: { scheduledAt: 'desc' } },
        },
      },
      teacherProfile: {
        include: {
          timeSlots: true,
          lessons: { take: 10, orderBy: { scheduledAt: 'desc' } },
        },
      },
    },
  });

  if (!user) throw { status: 404, message: 'User not found' };
  const { passwordHash: _, ...safeUser } = user;
  return safeUser;
}

export async function updateUser(id: string, data: any) {
  const { levelId, level, notes, totalPoints, streakDays, bio, specialties, ...userData } = data;

  const existing = await prisma.user.findUnique({
    where: { id },
    include: { studentProfile: true, teacherProfile: true },
  });
  if (!existing) throw { status: 404, message: 'User not found' };

  let resolvedLevelId = levelId;
  let resolvedLevelEnum = level;
  if (resolvedLevelId) {
    const lvlRecord = await prisma.level.findUnique({ where: { id: resolvedLevelId } });
    if (lvlRecord && Object.values(HebrewLevel).includes(lvlRecord.code as any)) {
      resolvedLevelEnum = lvlRecord.code as HebrewLevel;
    }
  } else if (level && !levelId) {
    const lvlRecord = await prisma.level.findFirst({ where: { code: level } });
    if (lvlRecord) {
      resolvedLevelId = lvlRecord.id;
    }
  }

  if (userData.role && !userData.roleDefinitionId) {
    const roleDef = await prisma.roleDefinition.findFirst({ where: { name: userData.role } });
    if (roleDef) {
      userData.roleDefinitionId = roleDef.id;
    }
  } else if (userData.roleDefinitionId) {
    const roleDef = await prisma.roleDefinition.findUnique({ where: { id: userData.roleDefinitionId } });
    if (roleDef && Object.values(Role).includes(roleDef.name as any)) {
      userData.role = roleDef.name as Role;
    }
  }

  if (userData.email && userData.email.trim().toLowerCase() !== existing.email.toLowerCase()) {
    const emailConflict = await prisma.user.findUnique({
      where: { email: userData.email.trim().toLowerCase() },
    });
    if (emailConflict) {
      throw {
        status: 409,
        message: `User with email "${userData.email}" already exists. Please choose a different email address.`,
      };
    }
    userData.email = userData.email.trim().toLowerCase();
  }

  const isTargetTeacher = userData.role === Role.TEACHER || (!userData.role && existing.role === Role.TEACHER);
  const isTargetStudent = userData.role === Role.STUDENT || (!userData.role && existing.role === Role.STUDENT);

  const user = await prisma.user.update({
    where: { id },
    data: {
      ...userData,
      ...(existing.studentProfile ? {
        studentProfile: {
          update: {
            ...(resolvedLevelId !== undefined && { levelId: resolvedLevelId }),
            ...(resolvedLevelEnum !== undefined && { level: resolvedLevelEnum }),
            ...(notes !== undefined && { notes }),
            ...(totalPoints !== undefined && { totalPoints }),
            ...(streakDays !== undefined && { streakDays }),
          },
        },
      } : isTargetStudent ? {
        studentProfile: {
          create: {
            ...(resolvedLevelId && { levelId: resolvedLevelId }),
            level: resolvedLevelEnum || HebrewLevel.BEGINNER,
            notes: notes || '',
            totalPoints: totalPoints || 0,
            streakDays: streakDays || 0,
          },
        },
      } : {}),
      ...(existing.teacherProfile ? {
        teacherProfile: {
          update: {
            ...(bio !== undefined && { bio }),
            ...(specialties !== undefined && { specialties }),
          },
        },
      } : isTargetTeacher ? {
        teacherProfile: {
          create: {
            bio: bio || '',
            specialties: specialties || [],
          },
        },
      } : {}),
    },
    include: {
      studentProfile: {
        include: {
          levelModel: true,
        },
      },
      teacherProfile: true,
      nativeLanguage: true,
      learningLanguage: true,
      roleDefinition: true,
    },
  });

  if (userData.role && userData.role !== existing.role) {
    await invalidateRolePermissionCache(existing.role);
    await invalidateRolePermissionCache(userData.role);
  }

  await invalidateUserAuthCache(id);

  const { passwordHash: _, ...safeUser } = user;
  return safeUser;
}

export async function deactivateUser(id: string) {
  const updated = await prisma.user.update({
    where: { id },
    data: { isActive: false },
  });
  await invalidateUserAuthCache(id);
  return updated;
}

export async function forceResetPassword(id: string, newPass: string) {
  const passwordHash = await hashPassword(newPass);
  return prisma.user.update({
    where: { id },
    data: { passwordHash, mustChangePw: true },
  });
}

export async function updateNotificationPreferences(
  userId: string,
  data: {
    reminder24hEnabled?: boolean;
    reminder1hEnabled?: boolean;
    reminder24hMinutes?: number;
    reminder1hMinutes?: number;
    mutedCategories?: string[];
  }
) {
  return prisma.userNotificationPreference.upsert({
    where: { userId },
    update: data,
    create: {
      userId,
      ...data,
    },
  });
}

export async function getFamilyForUser(userId: string) {
  const current = await prisma.user.findUnique({
    where: { id: userId },
    select: {
      id: true,
      email: true,
      phone: true,
      firstName: true,
      lastName: true,
      parentId: true,
      isParent: true,
      familyRole: true,
      role: true,
    },
  });

  if (!current) throw { status: 404, message: 'User not found' };

  // Determine root parent ID
  const effectiveParentId = current.parentId || current.id;

  const [parent, children] = await Promise.all([
    prisma.user.findUnique({
      where: { id: effectiveParentId },
      select: {
        id: true,
        email: true,
        phone: true,
        firstName: true,
        lastName: true,
        role: true,
        isParent: true,
        familyRole: true,
        languagePref: true,
        studentProfile: {
          include: {
            levelModel: true,
            sessionBalances: { include: { sessionType: true } },
            packages: { include: { package: true } },
          },
        },
      },
    }),
    prisma.user.findMany({
      where: { parentId: effectiveParentId, isActive: true },
      select: {
        id: true,
        email: true,
        phone: true,
        firstName: true,
        lastName: true,
        role: true,
        isParent: true,
        familyRole: true,
        languagePref: true,
        studentProfile: {
          include: {
            levelModel: true,
            sessionBalances: { include: { sessionType: true } },
            packages: { include: { package: true } },
          },
        },
      },
      orderBy: { createdAt: 'asc' },
    }),
  ]);

  const hasFamily = Boolean((parent && parent.isParent) || children.length > 0 || current.parentId);

  return {
    hasFamily,
    parentId: effectiveParentId,
    parent,
    children,
    members: parent ? [parent, ...children] : children,
  };
}

export async function linkFamily(parentId: string, childUserId: string, familyRole?: string) {
  if (parentId === childUserId) {
    throw { status: 400, message: 'Cannot link a user to themselves' };
  }
  const parent = await prisma.user.findUnique({ where: { id: parentId } });
  if (!parent) throw { status: 404, message: 'Parent user not found' };

  await prisma.user.update({
    where: { id: parentId },
    data: { isParent: true, familyRole: parent.familyRole || 'PARENT' },
  });

  const updatedChild = await prisma.user.update({
    where: { id: childUserId },
    data: {
      parentId,
      familyRole: familyRole || 'CHILD',
    },
  });

  await logAuditEvent({
    userId: parentId,
    action: 'FAMILY_LINKED',
    entityType: 'User',
    entityId: childUserId,
    metaJson: { parentId, childUserId, familyRole: familyRole || 'CHILD' },
  });

  return updatedChild;
}

export async function unlinkFamily(childUserId: string) {
  const child = await prisma.user.findUnique({ where: { id: childUserId } });
  if (!child) throw { status: 404, message: 'User not found' };

  const updatedChild = await prisma.user.update({
    where: { id: childUserId },
    data: {
      parentId: null,
      familyRole: null,
    },
  });

  await logAuditEvent({
    userId: childUserId,
    action: 'FAMILY_UNLINKED',
    entityType: 'User',
    entityId: childUserId,
    metaJson: { previousParentId: child.parentId },
  });

  return updatedChild;
}

export async function switchFamilyProfile(currentUserId: string, targetUserId: string) {
  if (currentUserId === targetUserId) {
    const user = await prisma.user.findUnique({
      where: { id: targetUserId },
      include: {
        studentProfile: { include: { levelModel: true } },
        teacherProfile: true,
        parent: true,
        children: true,
      },
    });
    if (!user) throw { status: 404, message: 'User not found' };
    const { passwordHash: _, ...safeUser } = user;
    const tokenPayload = {
      userId: user.id,
      email: user.email,
      role: user.role,
    };
    const token = generateAccessToken(tokenPayload);
    const refreshToken = generateRefreshToken(tokenPayload);
    const refreshHash = crypto.createHash('sha256').update(refreshToken).digest('hex');
    await prisma.refreshToken.create({
      data: {
        userId: user.id,
        tokenHash: refreshHash,
        expiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
      },
    });
    return { token, refreshToken, user: safeUser };
  }

  // Verify that current user and target user belong to the same family
  const [currentUser, targetUser] = await Promise.all([
    prisma.user.findUnique({
      where: { id: currentUserId },
      select: { id: true, parentId: true, isParent: true },
    }),
    prisma.user.findUnique({
      where: { id: targetUserId },
      include: {
        studentProfile: { include: { levelModel: true } },
        teacherProfile: true,
        parent: true,
        children: true,
      },
    }),
  ]);

  if (!currentUser || !targetUser) {
    throw { status: 404, message: 'User not found' };
  }

  const isParentOfTarget = currentUser.id === targetUser.parentId;
  const isChildOfTarget = currentUser.parentId === targetUser.id;
  const isSiblingOfTarget = Boolean(currentUser.parentId && currentUser.parentId === targetUser.parentId);

  if (!isParentOfTarget && !isChildOfTarget && !isSiblingOfTarget) {
    throw { status: 403, message: 'Unauthorized: target user is not part of your family account' };
  }

  const tokenPayload = {
    userId: targetUser.id,
    email: targetUser.email,
    role: targetUser.role,
  };
  const token = generateAccessToken(tokenPayload);
  const refreshToken = generateRefreshToken(tokenPayload);
  const refreshHash = crypto.createHash('sha256').update(refreshToken).digest('hex');
  await prisma.refreshToken.create({
    data: {
      userId: targetUser.id,
      tokenHash: refreshHash,
      expiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000),
    },
  });

  const { passwordHash: _, ...safeUser } = targetUser;
  return { token, refreshToken, user: safeUser };
}

/**
 * Admin: Edit student profile, multi-language learning tracks (with independent levels),
 * and optionally change/assign a package.
 */
export async function updateStudentProfileAndTracks(
  userId: string,
  data: {
    firstName?: string;
    lastName?: string;
    email?: string;
    phone?: string | null;
    nativeLanguageId?: string | null;
    learningTracks?: Array<{
      languageId?: string | null;
      languageCode: string;
      levelId?: string | null;
      levelCode: string;
    }>;
    packageId?: string | null;
    notes?: string | null;
  },
  actorId: string
) {
  const existing = await prisma.user.findUnique({
    where: { id: userId },
    include: { studentProfile: true },
  });
  if (!existing) {
    throw { status: 404, message: 'User not found' };
  }

  let studentProfile = existing.studentProfile;
  if (!studentProfile && existing.role === Role.STUDENT) {
    studentProfile = await prisma.student.create({
      data: { userId: existing.id, level: 'BEGINNER' },
    });
  }

  const updateUserData: any = {};
  if (data.firstName !== undefined) updateUserData.firstName = data.firstName.trim();
  if (data.lastName !== undefined) updateUserData.lastName = data.lastName.trim();
  if (data.phone !== undefined) updateUserData.phone = data.phone?.trim() || null;
  if (data.nativeLanguageId !== undefined) updateUserData.nativeLanguageId = data.nativeLanguageId || null;

  if (data.email !== undefined && data.email.trim().toLowerCase() !== existing.email) {
    const nextEmail = data.email.trim().toLowerCase();
    const collision = await prisma.user.findUnique({ where: { email: nextEmail } });
    if (collision) {
      throw { status: 409, message: `Email "${nextEmail}" is already in use.` };
    }
    updateUserData.email = nextEmail;
  }

  // Handle multi-language learning tracks
  if (studentProfile && Array.isArray(data.learningTracks)) {
    const validTracks = data.learningTracks
      .map((t) => ({
        languageCode: (t.languageCode || '').trim().toLowerCase(),
        languageId: t.languageId || null,
        levelId: t.levelId || null,
        levelCode: (t.levelCode || 'A1').trim().toUpperCase(),
      }))
      .filter((t) => t.languageCode);

    // Resolve missing languageId/levelId from DB
    const [allLanguages, allLevels] = await Promise.all([
      prisma.language.findMany({ select: { id: true, code: true } }),
      prisma.level.findMany({ select: { id: true, code: true } }),
    ]);
    const langByCode = new Map(allLanguages.map((l) => [l.code.toLowerCase(), l.id]));
    const levelByCode = new Map(allLevels.map((l) => [l.code.toUpperCase(), l.id]));

    await prisma.$transaction(async (tx) => {
      await tx.studentLearningTrack.deleteMany({
        where: { studentId: studentProfile!.id },
      });

      if (validTracks.length > 0) {
        await tx.studentLearningTrack.createMany({
          data: validTracks.map((t) => ({
            studentId: studentProfile!.id,
            languageCode: t.languageCode,
            languageId: t.languageId || langByCode.get(t.languageCode) || null,
            levelCode: t.levelCode,
            levelId: t.levelId || levelByCode.get(t.levelCode) || null,
          })),
        });
      }
    });

    // Keep legacy single-language fields in sync with the primary track
    if (validTracks.length > 0) {
      const primary = validTracks[0];
      updateUserData.learningLanguageId = primary.languageId || langByCode.get(primary.languageCode) || null;
      const levelEnumMap: Record<string, HebrewLevel> = {
        A1: 'BEGINNER',
        A2: 'ELEMENTARY',
        B1: 'INTERMEDIATE',
        B2: 'UPPER_INTERMEDIATE',
        C1: 'ADVANCED',
        C2: 'FLUENT',
        NATIVE: 'FLUENT',
      };
      await prisma.student.update({
        where: { id: studentProfile.id },
        data: {
          levelId: primary.levelId || levelByCode.get(primary.levelCode) || null,
          level: levelEnumMap[primary.levelCode] || 'BEGINNER',
          ...(data.notes !== undefined ? { notes: data.notes } : {}),
        },
      });
    } else if (data.notes !== undefined) {
      await prisma.student.update({
        where: { id: studentProfile.id },
        data: { notes: data.notes },
      });
    }
  } else if (studentProfile && data.notes !== undefined) {
    await prisma.student.update({
      where: { id: studentProfile.id },
      data: { notes: data.notes },
    });
  }

  if (Object.keys(updateUserData).length > 0) {
    await prisma.user.update({
      where: { id: userId },
      data: updateUserData,
    });
  }

  // Optionally assign/change package immediately
  if (studentProfile && data.packageId) {
    await assignPackageToStudent({
      packageId: data.packageId,
      studentId: studentProfile.id,
      assignedById: actorId,
      startDate: new Date(),
    });
  }

  await invalidateUserAuthCache(userId);
  await Promise.all([
    cacheInvalidatePrefix('student:'),
    cacheInvalidatePrefix('teachers:students:'),
    cacheInvalidatePrefix('analytics:'),
  ]);

  await logAuditEvent({
    userId: actorId,
    action: 'STUDENT_PROFILE_UPDATED',
    entityType: 'User',
    entityId: userId,
    metaJson: {
      tracks: data.learningTracks?.map((t) => `${t.languageCode}:${t.levelCode}`),
      packageId: data.packageId || undefined,
    },
  });

  const updated = await prisma.user.findUnique({
    where: { id: userId },
    include: {
      nativeLanguage: true,
      learningLanguage: true,
      roleDefinition: true,
      studentProfile: {
        include: {
          levelModel: true,
          learningTracks: {
            include: {
              language: true,
              level: true,
            },
            orderBy: { createdAt: 'asc' },
          },
          sessionBalances: { include: { sessionType: true } },
          packages: { include: { package: true }, orderBy: { createdAt: 'desc' }, take: 5 },
        },
      },
    },
  });

  if (updated) {
    const { passwordHash: _, ...safe } = updated;
    return safe;
  }
  return null;
}

/**
 * Admin: Grant 1 or more gift / bonus lessons directly to a student's session balance.
 */
export async function addBonusLessonsToStudent(
  userId: string,
  data: {
    sessionTypeId: string;
    quantity?: number;
    reason?: string;
  },
  actorId: string
) {
  const qty = Math.max(1, Math.min(50, Math.round(Number(data.quantity) || 1)));
  const reason = (data.reason || 'Gift / Bonus Lesson').trim();

  const [user, sessionType] = await Promise.all([
    prisma.user.findUnique({
      where: { id: userId },
      include: { studentProfile: true },
    }),
    prisma.sessionType.findUnique({ where: { id: data.sessionTypeId } }),
  ]);

  if (!user) throw { status: 404, message: 'User not found' };
  if (!sessionType) throw { status: 404, message: 'Session type not found' };

  let student = user.studentProfile;
  if (!student) {
    student = await prisma.student.create({
      data: { userId: user.id, level: 'BEGINNER' },
    });
  }

  const expiresAt = new Date(Date.now() + 365 * 24 * 60 * 60 * 1000);

  const updatedBalance = await prisma.$transaction(async (tx) => {
    const bal = await tx.studentSessionBalance.upsert({
      where: {
        studentId_sessionTypeId: {
          studentId: student!.id,
          sessionTypeId: sessionType.id,
        },
      },
      update: {
        balance: { increment: qty },
        expiresAt,
      },
      create: {
        studentId: student!.id,
        sessionTypeId: sessionType.id,
        balance: qty,
        expiresAt,
      },
      include: { sessionType: true },
    });

    await tx.sessionBalanceLedger.create({
      data: {
        studentId: student!.id,
        sessionTypeId: sessionType.id,
        delta: qty,
        balanceAfter: bal.balance,
        reason: `GIFT_BONUS: ${reason}`,
        createdById: actorId,
      },
    });

    return bal;
  });

  // Notify student in-app
  try {
    await prisma.notification.create({
      data: {
        userId: user.id,
        title: qty === 1 ? '🎁 You received a Gift Lesson!' : `🎁 You received ${qty} Gift Lessons!`,
        body: `An admin added ${qty} × ${sessionType.durationMinutes}-min bonus lesson(s) to your balance. Note: ${reason}`,
        type: 'BONUS_LESSON',
        category: 'SYSTEM',
        priority: 'HIGH',
      },
    });
  } catch {
    // Non-fatal
  }

  await logAuditEvent({
    userId: actorId,
    action: 'BONUS_LESSON_GRANTED',
    entityType: 'Student',
    entityId: student.id,
    metaJson: {
      quantity: qty,
      sessionType: sessionType.name,
      balanceAfter: updatedBalance.balance,
      reason,
    },
  });

  await Promise.all([
    cacheInvalidatePrefix('student:'),
    cacheInvalidatePrefix('teachers:students:'),
    cacheInvalidatePrefix('analytics:'),
  ]);

  return {
    success: true,
    balance: updatedBalance,
    addedQuantity: qty,
    sessionType,
  };
}

