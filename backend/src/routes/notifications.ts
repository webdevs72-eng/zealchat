import { Router } from 'express';
const router = Router();

// TODO: Implement notifications routes
router.get('/', (req, res) => {
  res.json({ message: 'notifications routes - coming soon' });
});

export default router;
