CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TABLE IF NOT EXISTS transaction (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  amount NUMERIC NOT NULL DEFAULT 0,
  txn_type TEXT NOT NULL DEFAULT 'expense',
  category TEXT NOT NULL DEFAULT 'Other',
  txn_date TIMESTAMPTZ NOT NULL DEFAULT now(),
  description TEXT DEFAULT '',
  is_recurring BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_transaction_user_id ON transaction (user_id);

CREATE TRIGGER trg_transaction_updated_at BEFORE UPDATE ON transaction FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TABLE IF NOT EXISTS recurring_rule (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  amount NUMERIC NOT NULL DEFAULT 0,
  txn_type TEXT NOT NULL DEFAULT 'expense',
  category TEXT NOT NULL DEFAULT 'Other',
  description TEXT DEFAULT '',
  frequency TEXT NOT NULL DEFAULT 'monthly',
  interval_count INTEGER NOT NULL DEFAULT 1,
  start_date TIMESTAMPTZ NOT NULL DEFAULT now(),
  next_run_at TIMESTAMPTZ DEFAULT null,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_recurring_rule_user_id ON recurring_rule (user_id);

CREATE TRIGGER trg_recurring_rule_updated_at BEFORE UPDATE ON recurring_rule FOR EACH ROW EXECUTE FUNCTION update_updated_at();

ALTER TABLE transaction ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own transactions" ON transaction FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY "Users can insert own transactions" ON transaction FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Users can update own transactions" ON transaction FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Users can delete own transactions" ON transaction FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

ALTER TABLE recurring_rule ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own recurring rules" ON recurring_rule FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY "Users can insert own recurring rules" ON recurring_rule FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Users can update own recurring rules" ON recurring_rule FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));

CREATE POLICY "Users can delete own recurring rules" ON recurring_rule FOR DELETE TO authenticated USING (user_id = (select auth.uid()));



-- Stats function for transaction

CREATE OR REPLACE FUNCTION get_transaction_stats()
RETURNS TABLE(total_count bigint, avg_amount numeric, sum_amount numeric)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    count(*)::bigint,
    avg(amount)::numeric,
    sum(amount)::numeric
  FROM public.transaction;
$$;



-- Stats function for recurring_rule

CREATE OR REPLACE FUNCTION get_recurring_rule_stats()
RETURNS TABLE(total_count bigint, avg_amount numeric, sum_amount numeric, avg_interval_count numeric, sum_interval_count numeric)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT
    count(*)::bigint,
    avg(amount)::numeric,
    sum(amount)::numeric,
    avg(interval_count)::numeric,
    sum(interval_count)::numeric
  FROM public.recurring_rule;
$$;