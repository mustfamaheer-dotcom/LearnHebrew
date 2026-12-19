import { Router } from 'express';
import * as controller from './placement-test.controller';
import { authenticate, requireRoles } from '../../middleware/auth';
import { requirePermission } from '../../middleware/permission';
import { placementTestLimiter } from '../../middleware/rateLimiter';
import { Role } from '@prisma/client';

const router = Router();

// ==========================================
// Public Endpoints (Accessible for candidates with rate limiting)
// ==========================================
router.get('/assessments', controller.listPublicAssessments);
router.get('/config', controller.getPublicQuestions);
router.post('/check-eligibility', placementTestLimiter, controller.checkEligibility);
router.post('/check-answer', controller.checkAnswer);
router.post('/submit', placementTestLimiter, controller.submitTest);

// ==========================================
// Administrative & Staff Endpoints (RBAC Matrix Enforced)
// ==========================================
router.get(
  '/admin/assessments',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('placement_test:view_submissions'),
  controller.listAdminAssessments
);

router.post(
  '/admin/assessments',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN),
  requirePermission('placement_test:manage_assessments'),
  controller.createAssessment
);

router.put(
  '/admin/assessments/:id',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN),
  requirePermission('placement_test:manage_assessments'),
  controller.updateAssessment
);

router.delete(
  '/admin/assessments/:id',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN),
  requirePermission('placement_test:manage_assessments'),
  controller.deleteAssessment
);

router.get(
  '/submissions',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('placement_test:view_submissions'),
  controller.listSubmissions
);

router.get(
  '/submissions/:id',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('placement_test:view_submissions'),
  controller.getSubmission
);

router.post(
  '/submissions/:id/allow-retake',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.CS),
  requirePermission('placement_test:allow_retake'),
  controller.allowRetake
);

router.post(
  '/submissions/:id/convert-to-student',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('placement_test:convert_student'),
  controller.convertToStudent
);

router.get(
  '/questions',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('placement_test:view_submissions'),
  controller.getAdminQuestions
);

router.post(
  '/questions',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN),
  requirePermission('placement_test:manage_assessments'),
  controller.saveQuestion
);

router.put(
  '/questions/:id',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN),
  requirePermission('placement_test:manage_assessments'),
  controller.saveQuestion
);

router.delete(
  '/questions/:id',
  authenticate,
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN),
  requirePermission('placement_test:manage_assessments'),
  controller.deleteQuestion
);

export default router;
