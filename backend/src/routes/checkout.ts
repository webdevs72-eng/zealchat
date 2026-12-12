import { Router } from 'express';
const router = Router();

// TODO: Implement checkout routes
router.get('/', (req, res) => {
  res.json({ message: 'checkout routes - coming soon' });
});

export default router;
