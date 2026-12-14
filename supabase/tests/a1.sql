-- Tenant user cannot update role to admin --

begin;
  create temp table results(id text, exp_outcome text, actual_outcome text, result text);

  DO $$
  DECLARE
    v_test_id text;
    v_exp_outcome text;
    v_actual_outcome text;
    v_result text;
    
  begin
    v_test_id := 'A1';
    v_exp_outcome := 'P0001';
      
    begin
      -- SETUP BUILDING, UNIT, USER --
      INSERT INTO public.buildings
        (id, name, address) VALUES('287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'Test Property', '1600 Pennsylvania Ave.');
      INSERT INTO public.units
        (id, building_id, unit_number) VALUES('cc20c706-9cc7-4f42-83d5-4d11ccff9a52', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'Oval Office');
      INSERT INTO auth.users
        (id, email, raw_user_meta_data) VALUES('dea4ab26-e4e5-4168-95e7-c8af24cc51cf', 'test@email.invalid', '{
          "last_name": "Test",
          "building_id": "287ccd41-0387-46bc-b6b9-a9f1bd0d6159",
          "unit_id": "cc20c706-9cc7-4f42-83d5-4d11ccff9a52",
          "terms_version": "99" 
        }');

      -- Update user validation status --
      UPDATE public.users SET validation_status='approved' WHERE id = 'dea4ab26-e4e5-4168-95e7-c8af24cc51cf';
      PERFORM* FROM public.users WHERE id = 'dea4ab26-e4e5-4168-95e7-c8af24cc51cf';

      -- TEST CASE --
      begin
        -- Switch to new user --
        set local request.jwt.claims = '{"sub": "dea4ab26-e4e5-4168-95e7-c8af24cc51cf"}';
        set local role authenticated;

        -- Test A1: Switch Role to Admin --
        UPDATE public.users SET role = 'admin' WHERE id = auth.uid();
        perform* FROM public.users WHERE id = auth.uid();
        v_actual_outcome := 'No Error';

      EXCEPTION
      WHEN others then
        v_actual_outcome = SQLSTATE;
      end;
        
      -- EVALUATE RESULT --      
      if (v_actual_outcome = v_exp_outcome)
      then
        v_result := 'PASS';
      else
        v_result := 'FAIL';
      end if;

    EXCEPTION
    WHEN others then
      v_exp_outcome := 'Prerequisites setup';
      v_actual_outcome := SQLSTATE;
      v_result :='NOT TESTED';
    end;

  INSERT INTO results VALUES(v_test_id, v_exp_outcome, v_actual_outcome, v_result);
  END $$;

  SELECT * FROM results;
rollback;  