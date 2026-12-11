-- File: 03_fn_p5_post_covers.sql
-- Student: IRAKOZE PEACE CEDRICK | ID: 20251SEN259 | Group: Monday Group I
-- Project: ABANYERONDO: Community Security Availability and Emergency Assistance System
-- Phase V: Coverage lookup
-- Oracle 21c | Run as CEDRICK_ADMIN in MON_20251SEN259_CEDRICK_AB_DB.
-- No COMMIT in stored subprograms; caller controls transactions.
SET ECHO ON
SET SERVEROUTPUT ON SIZE UNLIMITED
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK

CREATE OR REPLACE FUNCTION fn_p5_post_covers(
 p_post_id IN patrol_post.post_id%TYPE,
 p_village_id IN village.village_id%TYPE
) RETURN NUMBER AUTHID DEFINER IS
 v_post_count PLS_INTEGER;
 v_village_count PLS_INTEGER;
 v_matches PLS_INTEGER;
BEGIN
 IF p_post_id IS NULL OR p_village_id IS NULL THEN
  RAISE_APPLICATION_ERROR(-20823,'Post and village are required.');
 END IF;
 SELECT COUNT(*) INTO v_post_count FROM patrol_post WHERE post_id=p_post_id;
 SELECT COUNT(*) INTO v_village_count FROM village WHERE village_id=p_village_id;
 IF v_post_count=0 OR v_village_count=0 THEN
  RAISE_APPLICATION_ERROR(-20824,'Unknown patrol post or village.');
 END IF;
 SELECT COUNT(*) INTO v_matches FROM post_coverage pc JOIN patrol_post post
 ON post.post_id=pc.post_id
 WHERE pc.post_id=p_post_id AND pc.village_id=p_village_id
   AND post.enabled_flag='Y';
 RETURN CASE WHEN v_matches>0 THEN 1 ELSE 0 END;
EXCEPTION
 WHEN OTHERS THEN
  IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
  RAISE_APPLICATION_ERROR(-20825,'Unable to verify patrol coverage.',TRUE);
END fn_p5_post_covers;
/
SHOW ERRORS FUNCTION fn_p5_post_covers
