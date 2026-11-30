-- ==============================================================================
-- HerTrust AI - Read-Only Database Inspection Queries
-- ==============================================================================
-- These queries are 100% read-only.
-- Run these in your Supabase SQL Editor to check existing tables, columns,
-- and RLS policies prior to executing any migrations.
-- ==============================================================================

-- 1. Check existing tables in the public schema
SELECT 
    table_name 
FROM information_schema.tables 
WHERE table_schema = 'public'
ORDER BY table_name;

-- 2. Check Row Level Security (RLS) status for all public tables
SELECT 
    relname AS table_name,
    CASE WHEN relrowsecurity THEN 'ENABLED' ELSE 'DISABLED' END AS rls_status
FROM pg_class
JOIN pg_namespace ON pg_namespace.oid = pg_class.relnamespace
WHERE pg_namespace.nspname = 'public' 
  AND relkind = 'r'
ORDER BY relname;

-- 3. Check existing RLS policies on public tables
SELECT 
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual AS using_expression,
    with_check AS with_check_expression
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, cmd, policyname;

-- 4. Check existing columns for expenses, sellers, and delivery_records
SELECT 
    table_name,
    column_name,
    data_type,
    is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' 
  AND table_name IN ('expenses', 'sellers', 'delivery_records')
ORDER BY table_name, ordinal_position;
