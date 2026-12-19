import { Router } from 'express';
import { Role } from '@prisma/client';
import { authenticate, requireRoles } from '../../middleware/auth';
import { requirePermission } from '../../middleware/permission';
import * as controller from './free-trials.controller';

const router = Router();

router.use(authenticate);

// List free trials
router.get(
  '/',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS, Role.TEACHER),
  requirePermission('free_trials:view'),
  controller.listTrials
);

// Create a new free trial booking for a specific person
router.post(
  '/',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('free_trials:create'),
  controller.createTrial
);

// Update / reschedule a free trial
router.put(
  '/:id',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('free_trials:manage'),
  controller.updateTrial
);

// Quick status update
router.patch(
  '/:id/status',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS, Role.TEACHER),
  requirePermission('free_trials:manage'),
  controller.updateStatus
);

// One-click convert free trial prospect to Student account
router.post(
  '/:id/convert',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('free_trials:convert'),
  controller.convertToStudent
);

// Delete a free trial record
router.delete(
  '/:id',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  requirePermission('free_trials:manage'),
  controller.deleteTrial
);

export default router;
