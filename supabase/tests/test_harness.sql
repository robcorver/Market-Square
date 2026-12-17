begin;
  -- Create temporary table of test cases --
  CREATE TEMP TABLE cases (id text, actor text, statement text, check_statement text, expected text);

  -- Test Cases --
  -- Columns: id, actor, statement, check_statement, expected
  -- Expected: a SQLSTATE (42501 = RLS/permission, P0001 = our triggers),
  -- a row count, or the value returned by the check statement.

    -- A: Column protection (tenant changes own row) --
    INSERT INTO cases VALUES ('A1', 'tenant_a', $q$UPDATE public.users SET role = 'admin' WHERE id = auth.uid();$q$, null, 'P0001');
    INSERT INTO cases VALUES ('A2', 'tenant_a', $q$UPDATE public.users SET first_name = 'Test' WHERE id = auth.uid();$q$, null, '1');
    INSERT INTO cases VALUES ('A3', 'tenant_a', $q$UPDATE public.users SET reviewed_at = '2000-01-01' WHERE id = auth.uid();$q$, null, 'P0001');

    -- B: Status moves --
    INSERT INTO cases VALUES ('B1', 'tenant_inactive', $q$UPDATE public.users SET is_active = true WHERE id = auth.uid();$q$, null, 'P0001');
    INSERT INTO cases VALUES ('B2', 'tenant_a', $q$UPDATE public.users SET is_active = false WHERE id = auth.uid();$q$, null, '1');
    INSERT INTO cases VALUES ('B3', 'tenant_pending', $q$UPDATE public.users SET validation_status = 'approved' WHERE id = auth.uid();$q$, null, 'P0001');
    INSERT INTO cases VALUES ('B4', 'tenant_pending', $q$UPDATE public.users SET validation_status = 'rejected' WHERE id = auth.uid();$q$, $q$SELECT is_active::text FROM public.users WHERE id = '{tenant_pending}';$q$, 'false');
    INSERT INTO cases VALUES ('B5', 'tenant_a', $q$UPDATE public.users SET validation_status = 'rejected' WHERE id = auth.uid();$q$, null, 'P0001');
    INSERT INTO cases VALUES ('B6', 'tenant_rejected', $q$UPDATE public.users SET validation_status = 'pending' WHERE id = auth.uid();$q$, null, 'P0001');

    -- C: Visibility and row-level access --
    INSERT INTO cases VALUES ('C1', 'tenant_a', $q$SELECT * FROM public.users WHERE id = '{tenant_a}';$q$, null, '1');
    INSERT INTO cases VALUES ('C2', 'tenant_a', $q$SELECT * FROM public.users WHERE id = '{tenant_b}';$q$, null, '0');
    INSERT INTO cases VALUES ('C3', 'tenant_a', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{tenant_b}';$q$, null, '0');
    INSERT INTO cases VALUES ('C4', 'tenant_a', $q$DELETE FROM public.users WHERE id = auth.uid();$q$, null, '0');
    INSERT INTO cases VALUES ('C5', 'tenant_a', $q$INSERT INTO public.users (id, last_name, role) VALUES ('{orphan}', 'Administrator', 'admin');$q$, null, '42501');
    INSERT INTO cases VALUES ('C6', 'admin_a', $q$SELECT * FROM public.users WHERE id = '{tenant_a}';$q$, null, '1');
    INSERT INTO cases VALUES ('C7', 'admin_a', $q$SELECT * FROM public.users WHERE id = '{support_a}';$q$, null, '1');

    -- D: Admin and support powers --
    INSERT INTO cases VALUES ('D1', 'admin_a', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{tenant_a}';$q$, null, '1');
    INSERT INTO cases VALUES ('D2', 'admin_a', $q$UPDATE public.users SET role = 'admin' WHERE id = '{tenant_a}';$q$, null, '1');
    INSERT INTO cases VALUES ('D3', 'admin_a', $q$UPDATE public.users SET role = 'support' WHERE id = '{tenant_a}';$q$, null, 'P0001');
    INSERT INTO cases VALUES ('D4', 'admin_a', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{support_a}';$q$, null, '0');
    INSERT INTO cases VALUES ('D5', 'admin_a', $q$UPDATE public.users SET role = 'support' WHERE id = auth.uid();$q$, null, 'P0001');
    INSERT INTO cases VALUES ('D6', 'support_a', $q$UPDATE public.users SET role = 'support' WHERE id = '{admin_a}';$q$, null, '1');
    INSERT INTO cases VALUES ('D7', 'admin_a', $q$UPDATE public.users SET validation_status = 'approved' WHERE id = '{tenant_pending}';$q$, $q$SELECT (reviewed_at IS NOT NULL)::text FROM public.users WHERE id = '{tenant_pending}';$q$, 'true');
    INSERT INTO cases VALUES ('D8', 'admin_a', $q$UPDATE public.users SET validation_status = 'pending' WHERE id = '{tenant_a}';$q$, null, 'P0001');

    -- E: Powers require an approved, active account --
    INSERT INTO cases VALUES ('E1', 'admin_pending', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{tenant_a}';$q$, null, '0');
    INSERT INTO cases VALUES ('E2', 'admin_inactive', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{tenant_a}';$q$, null, '0');
    INSERT INTO cases VALUES ('E3', 'admin_rejected', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{tenant_a}';$q$, null, '0');
    INSERT INTO cases VALUES ('E4', 'support_pending', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{tenant_a}';$q$, null, '0');
    INSERT INTO cases VALUES ('E5', 'support_inactive', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{tenant_a}';$q$, null, '0');
    INSERT INTO cases VALUES ('E6', 'support_rejected', $q$UPDATE public.users SET first_name = 'X' WHERE id = '{tenant_a}';$q$, null, '0');

    -- G: Anonymous (not signed in) --
    INSERT INTO cases VALUES ('G1', 'anon', $q$SELECT * FROM public.users;$q$, null, '0');
    INSERT INTO cases VALUES ('G2', 'anon', $q$SELECT * FROM public.buildings WHERE id = '287ccd41-0387-46bc-b6b9-a9f1bd0d6159';$q$, null, '1');
    INSERT INTO cases VALUES ('G3', 'anon', $q$INSERT INTO public.buildings (name, address) VALUES ('X', 'Y');$q$, null, '42501');
    INSERT INTO cases VALUES ('G4', 'anon', $q$SELECT * FROM public.requests;$q$, null, '0');

  -- Create temporary table for test results --
  CREATE TEMP TABLE results(id text, exp_outcome text, actual_outcome text, result text);

  -- Create temporary table for test personas --
  CREATE TEMP TABLE personas(name text, id text);

  -- Create function to generate personas --
  CREATE FUNCTION PG_TEMP.CREATE_PERSONA(p_last_name text, p_building_id uuid, p_unit_id uuid, p_role user_role, p_validation_status validation_status, p_is_active boolean)
  RETURNS uuid AS $$
  declare
    v_user_id uuid;
    v_raw_user_meta_data jsonb;
  
  BEGIN -- Create user --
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

  -- Create function for acting on behalf of a persona --
  CREATE FUNCTION PG_TEMP.ACT_AS(p_id text)
  RETURNS void AS $$
  BEGIN
    -- Update Role --
      if p_id is null --Check for valid input --
      then -- Return Exception --
        raise exception 'user not found';
      elsif p_id = 'anon' -- Check / Set anonymous --
      then
        PERFORM set_config('request.jwt.claims','{}', true);
        set local role anon;
      else -- Switch to given user --
        PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', p_id::uuid)::text, true);
        set local role authenticated;
      end if;
      
  END $$
  LANGUAGE PLPGSQL;

  DO $$
  declare
    t RECORD; -- Test Case Record --
    p RECORD; -- Persona Record --
    v_actor text;
    v_statement text;
    v_check text;
    v_exp_outcome text;
    v_actual_outcome text;
    v_result text;
    v_rows_affected integer;
    v_setup_ok boolean := false;
    v_test_setup_ok boolean := false;

  begin -- Test Harness --
    BEGIN -- SETUP BUILDING, UNIT --
      INSERT INTO public.buildings
        (id, name, address) VALUES('287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'Test Property', '1600 Pennsylvania Ave.');
      INSERT INTO public.units
        (id, building_id, unit_number) VALUES('cc20c706-9cc7-4f42-83d5-4d11ccff9a52', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'Oval Office');
      INSERT INTO public.units
        (id, building_id, unit_number) VALUES('85440292-ffac-49b9-913b-8fa03d123f1a', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'Situation Room');

      -- Create Personas --
      INSERT INTO personas VALUES('tenant_a', PG_TEMP.CREATE_PERSONA('tenant_a', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'tenant' :: user_role, 'approved' :: validation_status, true));
      INSERT INTO personas VALUES('tenant_b', PG_TEMP.CREATE_PERSONA('tenant_b', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', '85440292-ffac-49b9-913b-8fa03d123f1a', 'tenant' :: user_role, 'approved' :: validation_status, true));
      INSERT INTO personas VALUES('tenant_pending', PG_TEMP.CREATE_PERSONA('tenant_pending', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'tenant' :: user_role, 'pending' :: validation_status, true));
      INSERT INTO personas VALUES('tenant_rejected', PG_TEMP.CREATE_PERSONA('tenant_rejected', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'tenant' :: user_role, 'rejected' :: validation_status, false));
      INSERT INTO personas VALUES('tenant_inactive', PG_TEMP.CREATE_PERSONA('tenant_inactive', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'tenant' :: user_role, 'approved' :: validation_status, false));
      INSERT INTO personas VALUES('admin_a', PG_TEMP.CREATE_PERSONA('admin_a', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'admin' :: user_role, 'approved' :: validation_status, true));
      INSERT INTO personas VALUES('admin_pending', PG_TEMP.CREATE_PERSONA('admin_pending', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'admin' :: user_role, 'pending' :: validation_status, true));
      INSERT INTO personas VALUES('admin_rejected', PG_TEMP.CREATE_PERSONA('admin_rejected', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'admin' :: user_role, 'rejected' :: validation_status, false));
      INSERT INTO personas VALUES('admin_inactive', PG_TEMP.CREATE_PERSONA('admin_inactive', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'admin' :: user_role, 'approved' :: validation_status, false));
      INSERT INTO personas VALUES('support_a', PG_TEMP.CREATE_PERSONA('support_a', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'support' :: user_role, 'approved' :: validation_status, true));
      INSERT INTO personas VALUES('support_pending', PG_TEMP.CREATE_PERSONA('support_pending', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'support' :: user_role, 'pending' :: validation_status, true));
      INSERT INTO personas VALUES('support_rejected', PG_TEMP.CREATE_PERSONA('support_rejected', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'support' :: user_role, 'rejected' :: validation_status, false));
      INSERT INTO personas VALUES('support_inactive', PG_TEMP.CREATE_PERSONA('support_inactive', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'support' :: user_role, 'approved' :: validation_status, false));

    -- Orphan: has an auth.users row but no profile (for the insert test C5) --
      INSERT INTO personas VALUES('orphan', PG_TEMP.CREATE_PERSONA('orphan', '287ccd41-0387-46bc-b6b9-a9f1bd0d6159', 'cc20c706-9cc7-4f42-83d5-4d11ccff9a52', 'tenant' :: user_role, 'approved' :: validation_status, true));
      DELETE FROM public.users WHERE id = (SELECT id::uuid FROM personas WHERE name = 'orphan');

    -- Anonymous actor: the id text 'anon' is a special value handled in act_as --
      INSERT INTO personas VALUES('anon', 'anon');

      v_setup_ok := true;

    EXCEPTION
    WHEN others then
      v_exp_outcome := 'Prerequisites Setup';
      v_actual_outcome = SQLSTATE;
      v_result := 'NOT TESTED';
      INSERT INTO results VALUES('SETUP', v_exp_outcome, v_actual_outcome, v_result);

    END; -- SETUP BUILDING, UNIT, PERSONAS --
    
    if v_setup_ok = true -- Execute on Successful Setup --
    then
      BEGIN
        FOR t IN (SELECT id, actor, statement, check_statement, expected FROM cases)
        LOOP -- LOOP OVER TEST CASES --
          -- Reset Variables --
          v_test_setup_ok := false;
          v_result := null;
          v_actual_outcome := null;
          v_actor := null;
          v_exp_outcome := t.expected;
          v_statement := t.statement;
          v_check := t.check_statement;

          -- Replace placeholder persona with actual --
          SELECT id INTO v_actor FROM personas WHERE name = t.actor;

          FOR p in (SELECT name, id FROM personas)
          LOOP
            v_statement := REPLACE(v_statement,'{'||p.name||'}', p.id);
            v_check := REPLACE(v_check,'{'||p.name||'}', p.id);
          END LOOP;       
        
          BEGIN -- EXECUTE TEST CASE --
            -- Set Actor --
            PERFORM PG_TEMP.act_as(v_actor);
            v_test_setup_ok := true;

            -- Execute Test Statement --
            EXECUTE v_statement;
            GET DIAGNOSTICS v_rows_affected := ROW_COUNT;

            -- Execute Check Statement --
            if v_check is not null AND v_rows_affected = 1
            then
              EXECUTE v_check INTO v_actual_outcome;
            else
              v_actual_outcome := v_rows_affected::text;
            end if;

            -- Reset --
            RAISE EXCEPTION 'Test Complete, Rollback Setup'
              USING ERRCODE = 'RESET';
          
          EXCEPTION -- Error Handling --
          WHEN SQLSTATE 'RESET' then
            null;
          WHEN OTHERS then
            v_actual_outcome := SQLSTATE;
          
          END;

          -- Evaluate Test Result --
          if v_test_setup_ok = false
          then v_result = 'NOT TESTED';
          elsif v_actual_outcome = v_exp_outcome
          then
            v_result := 'PASS';
          else
            v_result :='FAIL';
          end if;

          -- Update Results Table --
          INSERT INTO results VALUES(t.id, v_exp_outcome, v_actual_outcome, v_result);

          -- END TEST CASE --
        
        END LOOP; -- END TEST LOOP --
      
      END; 

    end if; -- Test Setup Condition --
  
  end $$;

-- Display Results --
SELECT * FROM results;

rollback;