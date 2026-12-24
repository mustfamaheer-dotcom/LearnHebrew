import { Response } from 'express';
import { AuthRequest } from '../../middleware/auth';
import { asyncHandler } from '../../utils/asyncHandler';
import * as service from './level-exams.service';

export const listExams = asyncHandler<AuthRequest>(async (req, res) => {
  const exams = await service.listExams();
  res.json(exams);
});

export const createExam = asyncHandler<AuthRequest>(async (req, res) => {
  const exam = await service.createExam(req.body);
  res.status(201).json(exam);
});

export const openExam = asyncHandler<AuthRequest>(async (req, res) => {
  const attempt = await service.openExamForStudent(
    req.params.examId,
    req.params.studentId,
    req.user!.userId
  );
  res.json(attempt);
});

export const getMyExams = asyncHandler<AuthRequest>(async (req, res) => {
  const attempts = await service.getStudentExams(req.user!.userId);
  res.json(attempts);
});

export const submitExam = asyncHandler<AuthRequest>(async (req, res) => {
  const result = await service.submitExamAttempt(
    req.params.id,
    req.user!.userId,
    req.body.answers
  );
  res.json(result);
});

export const adminReset = asyncHandler<AuthRequest>(async (req, res) => {
  const result = await service.adminResetExam(req.params.id);
  res.json(result);
});

export async function deleteExam(req: AuthRequest, res: Response) {
  try {
    await service.deleteExam(req.params.id);
    res.json({ success: true, message: 'Exam deleted successfully' });
  } catch (err: any) {
    res.status(err.status || 500).json({ error: err.message || 'Failed to delete exam' });
  }
}
