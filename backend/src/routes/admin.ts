import { Router } from 'express';
const router = Router();

// TODO: Implement admin routes
router.get('/', (req, res) => {
  res.json({ message: 'admin routes - coming soon' });
});

export default router;
