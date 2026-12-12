import { Router } from 'express';
const router = Router();

// TODO: Implement wallet routes
router.get('/', (req, res) => {
  res.json({ message: 'wallet routes - coming soon' });
});

export default router;
