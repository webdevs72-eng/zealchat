-- ============================================================================
-- REVIEWS TABLES - Product and Store Reviews with RLS
-- ============================================================================

-- Enable UUID extension if not already enabled
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Drop existing tables to start fresh
DROP TABLE IF EXISTS public.product_reviews CASCADE;
DROP TABLE IF EXISTS public.store_reviews CASCADE;

-- ============================================================================
-- 1. PRODUCT_REVIEWS TABLE
-- ============================================================================
-- Stores reviews for individual products in orders
CREATE TABLE public.product_reviews (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  product_id UUID NOT NULL,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  merchant_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
  CONSTRAINT unique_product_review UNIQUE (order_id, product_id, user_id)
);

-- Create indexes for product_reviews
CREATE INDEX product_reviews_user_id_idx ON public.product_reviews(user_id);
CREATE INDEX product_reviews_merchant_id_idx ON public.product_reviews(merchant_id);
CREATE INDEX product_reviews_product_id_idx ON public.product_reviews(product_id);
CREATE INDEX product_reviews_order_id_idx ON public.product_reviews(order_id);
CREATE INDEX product_reviews_created_at_idx ON public.product_reviews(created_at DESC);

-- Enable RLS for product_reviews
ALTER TABLE public.product_reviews ENABLE ROW LEVEL SECURITY;

-- RLS Policies for product_reviews
-- Allow users to view all reviews
CREATE POLICY "Anyone can view product reviews" ON public.product_reviews
  FOR SELECT USING (true);

-- Allow users to create reviews only for their own orders
CREATE POLICY "Users can create reviews for their orders" ON public.product_reviews
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Allow users to update their own reviews
CREATE POLICY "Users can update their own reviews" ON public.product_reviews
  FOR UPDATE USING (auth.uid() = user_id);

-- Allow users to delete their own reviews
CREATE POLICY "Users can delete their own reviews" ON public.product_reviews
  FOR DELETE USING (auth.uid() = user_id);

-- Create trigger to update updated_at
CREATE OR REPLACE FUNCTION public.update_product_reviews_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER product_reviews_updated_at_trigger
BEFORE UPDATE ON public.product_reviews
FOR EACH ROW
EXECUTE FUNCTION public.update_product_reviews_updated_at();

-- ============================================================================
-- 2. STORE_REVIEWS TABLE
-- ============================================================================
-- Stores reviews for entire stores/merchants
CREATE TABLE public.store_reviews (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  merchant_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
  CONSTRAINT unique_store_review UNIQUE (merchant_id, user_id, order_id)
);

-- Create indexes for store_reviews
CREATE INDEX store_reviews_merchant_id_idx ON public.store_reviews(merchant_id);
CREATE INDEX store_reviews_user_id_idx ON public.store_reviews(user_id);
CREATE INDEX store_reviews_order_id_idx ON public.store_reviews(order_id);
CREATE INDEX store_reviews_created_at_idx ON public.store_reviews(created_at DESC);

-- Enable RLS for store_reviews
ALTER TABLE public.store_reviews ENABLE ROW LEVEL SECURITY;

-- RLS Policies for store_reviews
-- Allow anyone to view store reviews
CREATE POLICY "Anyone can view store reviews" ON public.store_reviews
  FOR SELECT USING (true);

-- Allow users to create store reviews only for their completed orders
CREATE POLICY "Users can create store reviews for their orders" ON public.store_reviews
  FOR INSERT WITH CHECK (
    auth.uid() = user_id AND
    EXISTS (
      SELECT 1 FROM orders o
      WHERE o.id = order_id
      AND o.user_id = auth.uid()
      AND o.status = 'completed'
    )
  );

-- Allow users to update their own reviews
CREATE POLICY "Users can update their own store reviews" ON public.store_reviews
  FOR UPDATE USING (auth.uid() = user_id);

-- Allow users to delete their own reviews
CREATE POLICY "Users can delete their own store reviews" ON public.store_reviews
  FOR DELETE USING (auth.uid() = user_id);

-- Create trigger to update updated_at
CREATE OR REPLACE FUNCTION public.update_store_reviews_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER store_reviews_updated_at_trigger
BEFORE UPDATE ON public.store_reviews
FOR EACH ROW
EXECUTE FUNCTION public.update_store_reviews_updated_at();

-- ============================================================================
-- 3. HELPER FUNCTIONS
-- ============================================================================

-- Function to get merchant average store rating
CREATE OR REPLACE FUNCTION public.get_merchant_store_rating(p_merchant_id UUID)
RETURNS TABLE(avg_rating NUMERIC, total_reviews BIGINT) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    ROUND(AVG(sr.rating)::NUMERIC, 2) as avg_rating,
    COUNT(sr.id) as total_reviews
  FROM store_reviews sr
  WHERE sr.merchant_id = p_merchant_id;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Function to get product average rating
CREATE OR REPLACE FUNCTION public.get_product_rating(p_product_id UUID)
RETURNS TABLE(avg_rating NUMERIC, total_reviews BIGINT) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    ROUND(AVG(pr.rating)::NUMERIC, 2) as avg_rating,
    COUNT(pr.id) as total_reviews
  FROM product_reviews pr
  WHERE pr.product_id = p_product_id;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Function to get all reviews for a merchant (products + store)
CREATE OR REPLACE FUNCTION public.get_merchant_all_reviews(p_merchant_id UUID)
RETURNS TABLE(
  review_id UUID,
  review_type VARCHAR,
  user_id UUID,
  user_name TEXT,
  user_avatar TEXT,
  rating INTEGER,
  comment TEXT,
  created_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
  RETURN QUERY
  -- Product reviews
  SELECT 
    pr.id,
    'product'::VARCHAR,
    pr.user_id,
    u.full_name,
    u.avatar_url,
    pr.rating,
    pr.comment,
    pr.created_at
  FROM product_reviews pr
  JOIN profiles u ON pr.user_id = u.id
  WHERE pr.merchant_id = p_merchant_id
  
  UNION ALL
  
  -- Store reviews
  SELECT 
    sr.id,
    'store'::VARCHAR,
    sr.user_id,
    u.full_name,
    u.avatar_url,
    sr.rating,
    sr.comment,
    sr.created_at
  FROM store_reviews sr
  JOIN profiles u ON sr.user_id = u.id
  WHERE sr.merchant_id = p_merchant_id
  
  ORDER BY created_at DESC;
END;
$$ LANGUAGE plpgsql STABLE;
