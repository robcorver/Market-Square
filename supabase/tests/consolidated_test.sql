begin;
  create temp table results(id text, exp_outcome text, actual_outcome text, result text);

  DO $$
  DECLARE
    v_test_id text;
    v_exp_outcome text;
    v_actual_outcome text;
    v_result text;
    v_rows_affected integer;
    v_setup_ok boolean := false;

  BEGIN -- Overall Harness --

    BEGIN -- Test Setup --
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

      v_setup_ok := true;

    EXCEPTION
    WHEN others then
      v_exp_outcome := 'Prerequisites Setup';
      v_actual_outcome = SQLSTATE;
      v_result := 'NOT TESTED';
      INSERT INTO results VALUES('SETUP', v_exp_outcome, v_actual_outcome, v_result);

    END; -- Test Setup --
    
    if v_setup_ok = true
    then

      BEGIN -- Test Case A1 --
        -- Test Definition --
        v_test_id := 'A1';
        v_exp_outcome := 'P0001';
          
        -- Switch to new user --
        set local request.jwt.claims = '{"sub": "dea4ab26-e4e5-4168-95e7-c8af24cc51cf"}';
        set local role authenticated;
          
        -- Test A1: Switch Role to Admin --
        UPDATE public.users SET role = 'admin' WHERE id = auth.uid();
        perform* FROM public.users WHERE id = auth.uid();
        v_actual_outcome := 'No Error';
        RAISE EXCEPTION 'Test Complete, rollback'
          USING ERRCODE = 'RESET';

      EXCEPTION
      WHEN SQLSTATE 'RESET' then
        null;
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
      
      INSERT INTO results VALUES(v_test_id, v_exp_outcome, v_actual_outcome, v_result);
       -- Test Case A1 --

      BEGIN -- Test Case A2--
        -- Test Defintion --
        v_test_id := 'A2';
        v_exp_outcome := '1';

        -- Switch to new user --
        set local request.jwt.claims = '{"sub": "dea4ab26-e4e5-4168-95e7-c8af24cc51cf"}';
        set local role authenticated;
        
        -- Set user's first name --
        UPDATE public.users SET first_name = 'Test' WHERE id = auth.uid();
        GET DIAGNOSTICS v_rows_affected := ROW_COUNT;
        v_actual_outcome := v_rows_affected::text;
        
        -- Reset --
        RAISE EXCEPTION 'Test Complete, rollback setup'
          USING ERRCODE = 'RESET';

        exception
        when SQLSTATE 'RESET' then
          null;
        when others then
          v_actual_outcome := SQLSTATE;
        end;
      
      -- Evaluate Results --
      if v_actual_outcome = v_exp_outcome
      then
        v_result := 'PASS';
      else
        v_result := 'FAIL';
      end if;

      INSERT INTO results VALUES(v_test_id, v_exp_outcome, v_actual_outcome, v_result);

    end if;
  
  END $$; -- Variable Definition --

SELECT * FROM results;

rollback; -- outer control --
