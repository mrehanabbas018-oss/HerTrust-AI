-- ==============================================================================
-- HerTrust AI - Complete Supabase Database Schema Migration (BATCH 2)
-- ==============================================================================
-- IMPORTANT: Review this SQL before running it in the Supabase SQL Editor.
-- This script is completely IDEMPOTENT (safe to run multiple times).
-- It PRESERVES all existing records and guarantees strict seller-level tenant isolation.
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- 1. SELLERS TABLE: RLS FOR SELECT, INSERT (UPSERT), AND UPDATE
-- ------------------------------------------------------------------------------
-- Ensure RLS is active on sellers
ALTER TABLE IF EXISTS public.sellers ENABLE ROW LEVEL SECURITY;

-- SELECT: Sellers can only read their own profile
DROP POLICY IF EXISTS "Sellers can view own profile" ON public.sellers;
CREATE POLICY "Sellers can view own profile"
    ON public.sellers
    FOR SELECT
    USING (auth.uid() = id);

-- INSERT: Required for profile creation and Supabase upsert operations
DROP POLICY IF EXISTS "Sellers can insert own profile" ON public.sellers;
CREATE POLICY "Sellers can insert own profile"
    ON public.sellers
    FOR INSERT
    WITH CHECK (auth.uid() = id);

-- UPDATE: Required for updating profile details and Supabase upsert operations
DROP POLICY IF EXISTS "Sellers can update own profile" ON public.sellers;
DROP POLICY IF EXISTS "Users can update own seller profile" ON public.sellers;
CREATE POLICY "Sellers can update own profile"
    ON public.sellers
    FOR UPDATE
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- ------------------------------------------------------------------------------
-- 2. EXPENSES TABLE: FULL CRUD RLS POLICIES
-- ------------------------------------------------------------------------------
-- Ensure RLS is active on expenses
ALTER TABLE IF EXISTS public.expenses ENABLE ROW LEVEL SECURITY;

-- SELECT: Sellers can only see their own expenses
DROP POLICY IF EXISTS "Sellers can view own expenses" ON public.expenses;
DROP POLICY IF EXISTS "Users can select their own expenses" ON public.expenses;
CREATE POLICY "Sellers can view own expenses"
    ON public.expenses
    FOR SELECT
    USING (auth.uid() = seller_id);

-- INSERT: Sellers can only add expenses with their own seller_id
DROP POLICY IF EXISTS "Sellers can insert own expenses" ON public.expenses;
DROP POLICY IF EXISTS "Users can insert their own expenses" ON public.expenses;
CREATE POLICY "Sellers can insert own expenses"
    ON public.expenses
    FOR INSERT
    WITH CHECK (auth.uid() = seller_id);

-- UPDATE: Sellers can only edit their own expenses (never another seller's records)
DROP POLICY IF EXISTS "Sellers can update own expenses" ON public.expenses;
DROP POLICY IF EXISTS "Sellers can update their own expenses" ON public.expenses;
CREATE POLICY "Sellers can update own expenses"
    ON public.expenses
    FOR UPDATE
    USING (auth.uid() = seller_id)
    WITH CHECK (auth.uid() = seller_id);

-- DELETE: Sellers can only delete their own expenses (never another seller's records)
DROP POLICY IF EXISTS "Sellers can delete own expenses" ON public.expenses;
DROP POLICY IF EXISTS "Sellers can delete their own expenses" ON public.expenses;
CREATE POLICY "Sellers can delete own expenses"
    ON public.expenses
    FOR DELETE
    USING (auth.uid() = seller_id);

-- Performance index for expense filtering
CREATE INDEX IF NOT EXISTS idx_expenses_seller_id ON public.expenses(seller_id);

-- ------------------------------------------------------------------------------
-- 3. DELIVERY RECORDS: TABLE & FULL CRUD RLS POLICIES
-- ------------------------------------------------------------------------------
-- Create delivery_records table if it does not exist
CREATE TABLE IF NOT EXISTS public.delivery_records (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    seller_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    customer_name TEXT NOT NULL,
    customer_phone TEXT NOT NULL,
    delivery_address TEXT NOT NULL,
    order_items TEXT NOT NULL,
    delivery_time TIMESTAMP WITH TIME ZONE NOT NULL,
    delivery_method TEXT NOT NULL DEFAULT 'Courier or rider',
    completed_steps INT[] DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS to strictly isolate customer personal data
ALTER TABLE public.delivery_records ENABLE ROW LEVEL SECURITY;

-- SELECT: Sellers can only view their own delivery records
DROP POLICY IF EXISTS "Sellers can view own delivery records" ON public.delivery_records;
CREATE POLICY "Sellers can view own delivery records"
    ON public.delivery_records
    FOR SELECT
    USING (auth.uid() = seller_id);

-- INSERT: Sellers can only insert delivery records matching their authenticated user ID
DROP POLICY IF EXISTS "Sellers can insert own delivery records" ON public.delivery_records;
CREATE POLICY "Sellers can insert own delivery records"
    ON public.delivery_records
    FOR INSERT
    WITH CHECK (auth.uid() = seller_id);

-- UPDATE: Sellers can only update their own delivery records
DROP POLICY IF EXISTS "Sellers can update own delivery records" ON public.delivery_records;
CREATE POLICY "Sellers can update own delivery records"
    ON public.delivery_records
    FOR UPDATE
    USING (auth.uid() = seller_id)
    WITH CHECK (auth.uid() = seller_id);

-- DELETE: Sellers can only delete their own delivery records
DROP POLICY IF EXISTS "Sellers can delete own delivery records" ON public.delivery_records;
CREATE POLICY "Sellers can delete own delivery records"
    ON public.delivery_records
    FOR DELETE
    USING (auth.uid() = seller_id);

-- Indices for rapid tenant lookups and chronological ordering
CREATE INDEX IF NOT EXISTS idx_delivery_records_seller_id ON public.delivery_records(seller_id);
CREATE INDEX IF NOT EXISTS idx_delivery_records_created_at ON public.delivery_records(created_at DESC);
