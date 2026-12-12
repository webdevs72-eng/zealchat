import { Router } from 'express';
const router = Router();

// TODO: Implement pin routes
router.get('/', (req, res) => {
  res.json({ message: 'pin routes - coming soon' });
});

export default router;
