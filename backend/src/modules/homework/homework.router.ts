import { Router } from 'express';
import {
  listTemplatesHandler,
  getTemplateByIdHandler,
  createTemplateHandler,
  updateTemplateHandler,
  deleteTemplateHandler,
  listCatalogHandler,
  assignTemplateHandler,
  getHomeworkSolveHandler,
  submitInteractiveHandler,
  listHomeworkHandler,
  createHomeworkHandler,
  submitHomeworkHandler,
  reviewHomeworkHandler,
} from './homework.controller';
import { authenticate, requireRoles } from '../../middleware/auth';
import { requirePermission } from '../../middleware/permission';
import { Role } from '@prisma/client';
import { prisma } from '../../config/database';

const router = Router();

router.use(authenticate);

// Lightweight student list for homework assignment (includes brand-new students with 0 lessons)
router.get(
  '/assignable-students',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.TEACHER),
  requirePermission('homework:assign'),
  async (_req, res, next) => {
    try {
      const students = await prisma.student.findMany({
        where: { user: { isActive: true } },
        select: {
          id: true,
          level: true,
          user: {
            select: {
              id: true,
              firstName: true,
              lastName: true,
              email: true,
            },
          },
          levelModel: { select: { code: true, labelEn: true } },
        },
        orderBy: { createdAt: 'desc' },
      });
      res.json({ students });
    } catch (error) {
      next(error);
    }
  }
);

// 1. Admin Template Bank Management (RBAC Matrix Enforced)
router.get('/templates', requireRoles(Role.SUPER_ADMIN, Role.ADMIN), requirePermission('homework:view_bank'), listTemplatesHandler);
router.post('/templates', requireRoles(Role.SUPER_ADMIN, Role.ADMIN), requirePermission('homework:manage_bank'), createTemplateHandler);
router.get('/templates/:id', requireRoles(Role.SUPER_ADMIN, Role.ADMIN), requirePermission('homework:view_bank'), getTemplateByIdHandler);
router.put('/templates/:id', requireRoles(Role.SUPER_ADMIN, Role.ADMIN), requirePermission('homework:manage_bank'), updateTemplateHandler);
router.delete('/templates/:id', requireRoles(Role.SUPER_ADMIN, Role.ADMIN), requirePermission('homework:manage_bank'), deleteTemplateHandler);

// 2. Teacher Catalog & Assignment (RBAC Matrix Enforced)
router.get('/catalog', requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.TEACHER), requirePermission('homework:view_bank'), listCatalogHandler);
router.post('/assign-template', requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.TEACHER), requirePermission('homework:assign'), assignTemplateHandler);

// 3. Student Solve & Interactive Submission
router.get('/:id/solve', requireRoles(Role.STUDENT, Role.SUPER_ADMIN, Role.ADMIN), getHomeworkSolveHandler);
router.post('/:id/submit-interactive', requireRoles(Role.STUDENT), submitInteractiveHandler);

// 4. General / Legacy Homework Endpoints
router.get('/', listHomeworkHandler);
router.post('/', requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.TEACHER), createHomeworkHandler);
router.patch('/:id/submit', submitHomeworkHandler);
router.patch('/:id/review', requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.TEACHER), reviewHomeworkHandler);

export default router;
