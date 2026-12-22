import { Response, NextFunction } from 'express';
import { AuthRequest } from '../../middleware/auth';
import * as service from './payments.service';
import { processAndSaveWebP } from '../../utils/imageProcessor';

export async function listPayments(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const role = req.user?.role;
    const userId = req.user?.userId;

    const filters: any = {};
    if (role === 'SALES') {
      filters.createdById = userId;
    }
    if (req.query.status) {
      filters.status = req.query.status as any;
    }
    if (req.query.studentId) {
      filters.studentId = req.query.studentId as string;
    }

    const items = await service.listPayments(filters);
    res.json(items);
  } catch (err) {
    next(err);
  }
}

export async function createPayment(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const file = req.file;
    if (!file) {
      return res.status(400).json({ error: 'Screenshot proof is required' });
    }

    const { relativePath } = await processAndSaveWebP(file.buffer, 'payments', 80);

    const payment = await service.createPaymentWithScreenshot({
      studentId: req.body.studentId,
      packageId: req.body.packageId,
      notes: req.body.notes,
      createdById: req.user!.userId,
      screenshotUrl: relativePath,
      screenshotOriginalName: file.originalname,
    });

    res.status(201).json(payment);
  } catch (err) {
    next(err);
  }
}

export async function createMyPaymentSubmission(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const file = req.file;
    if (!file) {
      return res.status(400).json({ error: 'Payment confirmation screenshot is required' });
    }
    const { packageId, notes } = req.body;
    if (!packageId) {
      return res.status(400).json({ error: 'Please select a package' });
    }

    const { relativePath } = await processAndSaveWebP(file.buffer, 'payments', 80);

    const payment = await service.createPaymentWithScreenshot({
      studentId: req.user!.userId,
      packageId,
      notes,
      createdById: req.user!.userId,
      screenshotUrl: relativePath,
      screenshotOriginalName: file.originalname,
    });

    res.status(201).json(payment);
  } catch (err) {
    next(err);
  }
}

export async function uploadScreenshotOnly(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const file = req.file;
    if (!file) {
      return res.status(400).json({ error: 'Screenshot proof is required' });
    }

    const { relativePath } = await processAndSaveWebP(file.buffer, 'payments', 80);

    res.status(200).json({
      screenshotUrl: relativePath,
      originalName: file.originalname,
    });
  } catch (err) {
    console.error('[payments] uploadScreenshotOnly failed:', err);
    next(err);
  }
}

export async function approvePayment(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const result = await service.approvePayment(req.params.id, req.user!.userId);
    res.json(result);
  } catch (err) {
    next(err);
  }
}

export async function rejectPayment(req: AuthRequest, res: Response, next: NextFunction) {
  try {
    const result = await service.rejectPayment(req.params.id, req.user!.userId, req.body.reason);
    res.json(result);
  } catch (err) {
    next(err);
  }
}
