begin;
  -- Create table to store test results --
  create temp table results(id text, exp_outcome text, actual_outcome text, result text);

  -- Function to create test personas --
  CREATE FUNCTION PG_TEMP.CREATE_PERSONA(p_last_name text, p_building_id uuid, p_unit_id uuid, p_role user_role, p_validation_status validation_status, p_is_active boolean)
  RETURNS uuid AS $$
  declare
    v_user_id uuid;
    v_raw_user_meta_data jsonb;
  
  BEGIN
    -- Create user --
      -- Set variables --
        SELECT gen_random_uuid() into v_user_id;
        v_raw_user_meta_data := JSONB_build_object(
          'last_name', p_last_name,
          'building_id', p_building_id,
          'unit_id', p_unit_id,
          'terms_version', '99'
        );
    
      -- Insert user into auth.users (and trigger public.users) --
      INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES (v_user_id, p_last_name||'@email.invalid', v_raw_user_meta_data);

    -- Update user per function parameters --
      UPDATE public.users SET role = p_role, validation_status = p_validation_status, is_active = p_is_active WHERE id = v_user_id;

    RETURN v_user_id; 
  END $$
  LANGUAGE PLPGSQL;

  -- Function to set claim to given user id --
  CREATE FUNCTION PG_TEMP.ACT_AS(p_id uuid)
  RETURNS void AS $$
  BEGIN
    -- Switch to given user --
      PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', p_id)::text, true);
      set local role authenticated;
  END $$
  LANGUAGE PLPGSQL;

  DO $$
  DECLARE
    v_test_id text;
    v_exp_outcome text;
    v_actual_outcome text;
    v_result text;
    v_rows_affected integer;
    v_setup_ok boolean := false;
    v_tenant_a uuid;
    v_target uuid;
    v_test_setup_ok boolean := false;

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

      BEGIN -- Test Case A1: User updates own role to Admin --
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

      BEGIN -- Test Case A2: User updates own first_name --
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
      -- Test Case A2 --

    BEGIN -- Test Case B4: Pending user self-rejects --
      -- Test Definition --
      v_test_setup_ok := false;
      v_test_id := 'B4';
      v_exp_outcome := 'false';

      -- Setup persona(s) --
      SELECT PG_TEMP.CREATE_PERSONA('tenant_a', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'tenant' :: user_role, 'pending' :: validation_status, true) INTO v_tenant_a;
      PERFORM PG_TEMP.ACT_AS(v_tenant_a);
      v_test_setup_ok := true;

      -- Run test --
      UPDATE public.users SET validation_status = 'rejected' WHERE id = v_tenant_a;
      GET DIAGNOSTICS v_rows_affected := ROW_COUNT;

      if v_rows_affected = 1
      then
        SELECT is_active::text FROM public.users WHERE id = v_tenant_a INTO v_actual_outcome;
      else
        v_actual_outcome := v_rows_affected::text || ' Rows Affected';
      end if;

      RAISE EXCEPTION 'Test Complete, Rollback Setup'
        USING ERRCODE = 'RESET';

    EXCEPTION
    WHEN SQLSTATE 'RESET' then
      null;
    WHEN OTHERS then
      v_actual_outcome := SQLSTATE;
    end;

    -- Evaluate Result --
    if v_test_setup_ok = false
    then
      v_result := 'NOT TESTED';
    elseif v_actual_outcome = v_exp_outcome
    then
      v_result := 'PASS';
    else
      v_result := 'FAIL';
    end if;

    INSERT INTO results VALUES(v_test_id, v_exp_outcome, v_actual_outcome, v_result);
    -- Test Case B4 --


    BEGIN -- Test Case C5: Tenant user inserts Admin --
      -- Test Definition --
      v_test_setup_ok := false;
      v_test_id := 'C5';
      v_exp_outcome := '42501';

      -- Create Test Persona and remove from public.users --
      SELECT PG_TEMP.CREATE_PERSONA('tenant_a', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'tenant' :: user_role, 'approved' :: validation_status, true) INTO v_tenant_a;
      SELECT PG_TEMP.CREATE_PERSONA('target_persona', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'tenant' :: user_role, 'approved' :: validation_status, true) INTO v_target;
      DELETE FROM public.users WHERE(id = v_target);      

      -- Switch to new user --
      PERFORM PG_TEMP.ACT_AS(v_tenant_a);

      v_test_setup_ok := true;

      -- Insert new (admin) user --
      INSERT INTO public.users (id, last_name, role) VALUES (v_target, 'Administrator', 'admin');
      v_actual_outcome := 'No Error';

      -- Reset --
      RAISE EXCEPTION 'Test Complete, Rollback Setup'
        USING ERRCODE = 'RESET';
    
    EXCEPTION
    WHEN SQLSTATE 'RESET' then
      null;

    WHEN others then
      v_actual_outcome = SQLSTATE;
    end;

    -- Evaluate result --
    if v_test_setup_ok = false
    then
      v_result = 'NOT TESTED';
    elseif
      v_actual_outcome = v_exp_outcome
    then
      v_result = 'PASS';
    else
      v_result = 'FAIL';
    end if;

    INSERT INTO results VALUES(v_test_id, v_exp_outcome, v_actual_outcome, v_result);
    -- Test Case C5 --
  
  end if; -- Outer setup_ok check --

  END $$; -- Variable Definition --

SELECT * FROM results;

rollback; -- outer control --
