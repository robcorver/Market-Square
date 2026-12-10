-- Triggers for running functions on database

CREATE TRIGGER protect_requests_columns_trg 
BEFORE UPDATE ON public.requests 
FOR EACH ROW EXECUTE FUNCTION protect_select_requests_columns();

CREATE TRIGGER update_request 
BEFORE UPDATE ON public.requests 
FOR EACH ROW EXECUTE FUNCTION request_updated_by();

CREATE TRIGGER capture_admin_review_timestamp_trg 
BEFORE UPDATE ON public.users 
FOR EACH ROW EXECUTE FUNCTION capture_admin_review_timestamp();

CREATE TRIGGER create_user_trg
AFTER INSERT ON auth.users 
FOR EACH ROW EXECUTE FUNCTION create_user();

CREATE TRIGGER protect_users_columns_trg 
BEFORE UPDATE ON public.users 
FOR EACH ROW EXECUTE FUNCTION protect_users_columns();

CREATE TRIGGER set_deactivation_timestamp_trg 
BEFORE UPDATE ON public.users 
FOR EACH ROW EXECUTE FUNCTION set_deactivation_timestamp();

CREATE TRIGGER set_terms_accepted_at_trg 
BEFORE UPDATE ON public.users 
FOR EACH ROW EXECUTE FUNCTION set_terms_accepted_at();
