import { Response, NextFunction } from 'express';
import { AuthRequest } from '../../middleware/auth';
import { z } from 'zod';
import { FreeTrialStatus } from '@prisma/client';
import * as service from './free-trials.service';

const createSchema = z.object({
  studentName: z.string().trim().min(1, 'Name is required').max(150),
  studentEmail: z.string().trim().email('Invalid email').or(z.literal('')).nullable().optional(),
  studentPhone: z.string().trim().min(5, 'Phone number is required').max(40),
  nativeLanguage: z.enum(['ar', 'he', 'en']).nullable().optional(),
  targetLanguage: z.enum(['en', 'he', 'ar']).default('en'),
  levelEstimate: z.string().max(30).nullable().optional(),
  studentId: z.string().max(100).nullable().optional(),
  teacherId: z.string().max(100).nullable().optional(),
  scheduledAt: z.string().min(1, 'Date and time are required'),
  durationMinutes: z.coerce.number().int().min(10).max(120).default(25),
  meetingLink: z.string().trim().max(500).nullable().optional(),
  source: z.string().trim().max(50).nullable().optional(),
  notes: z.string().trim().max(1500).nullable().optional(),
});

const updateSchema = createSchema.partial().extend({
  status: z.nativeEnum(FreeTrialStatus).optional(),
  teacherFeedback: z.string().trim().max(1500).nullable().optional(),
});

const statusSchema = z.object({
  status: z.nativeEnum(FreeTrialStatus),
  teacherFeedback: z.string().trim().max(1500).optional(),
});

export async function listTrials(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const result = await service.listFreeTrials(req.query as any, req.user as any);
    res.json(result);
  } catch (err) {
    next(err);
  }
}

export async function createTrial(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const validated = createSchema.parse(req.body);
    const trial = await service.createFreeTrial(
      validated,
      req.user!.userId,
      req.user!.role as any
    );
    res.status(201).json({ success: true, trial });
  } catch (err) {
    next(err);
  }
}

export async function updateTrial(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const validated = updateSchema.parse(req.body);
    const trial = await service.updateFreeTrial(req.params.id, validated);
    res.json({ success: true, trial });
  } catch (err) {
    next(err);
  }
}

export async function updateStatus(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const validated = statusSchema.parse(req.body);
    const trial = await service.updateFreeTrialStatus(
      req.params.id,
      validated.status,
      validated.teacherFeedback
    );
    res.json({ success: true, trial });
  } catch (err) {
    next(err);
  }
}

export async function convertToStudent(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const result = await service.convertFreeTrialToStudent(req.params.id);
    res.json(result);
  } catch (err) {
    next(err);
  }
}

export async function deleteTrial(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    await service.deleteFreeTrial(req.params.id);
    res.json({ success: true });
  } catch (err) {
    next(err);
  }
}
