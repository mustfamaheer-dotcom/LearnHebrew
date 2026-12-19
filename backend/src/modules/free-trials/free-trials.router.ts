import { Router } from 'express';
import { Role } from '@prisma/client';
import { authenticate, requireRoles } from '../../middleware/auth';
import * as controller from './free-trials.controller';

const router = Router();

router.use(authenticate);

// List free trials (Admin, Super Admin, Sales, CS, and Teachers for their assigned trials)
router.get(
  '/',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS, Role.TEACHER),
  controller.listTrials
);

// Create a new free trial booking for a specific person
router.post(
  '/',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  controller.createTrial
);

// Update / reschedule a free trial
router.put(
  '/:id',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  controller.updateTrial
);

// Quick status update (also allowed for Teachers to mark COMPLETED / NO_SHOW)
router.patch(
  '/:id/status',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS, Role.TEACHER),
  controller.updateStatus
);

// One-click convert free trial prospect to Student account
router.post(
  '/:id/convert',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES, Role.CS),
  controller.convertToStudent
);

// Delete a free trial record
router.delete(
  '/:id',
  requireRoles(Role.SUPER_ADMIN, Role.ADMIN, Role.SALES),
  controller.deleteTrial
);

export default router;
