-- One-time data fix — Gandalf (2015 Suburban): NTB 08/12/2026 visit corrections
-- Reviewed by Joe before running. Run with:
--   npx supabase db query --linked -f supabase/scripts/20261213_gandalf_ntb_record_corrections.sql
--
-- WHY
--   1. Service record 4aa34185… was titled "Inspection - Brakes, Shocks, Battery & TPMS - No issues
--      reported". The receipt (NTB invoice 00026956) shows these as $0 courtesy lines (CHECK BRAKES,
--      CHECK SHOCKS, VERIFY BATTERY LIFE) with no results. Page 1 ends "CONTINUED...", and page 2
--      was never uploaded. "No issues reported" claims more than the receipt says, and it conflicts
--      with the known-bad front brakes.
--   2. Visit 7bdcbfce…'s notes give the VIN as 1GNSHKKC2FR737038. The receipt (checked on a zoomed
--      crop) and the vehicle record both read 1GNSKKKC2FR737038.
--
-- WHAT
--   1. Retitle the record and add a note explaining what the receipt does and doesn't show.
--      Category stays 'inspection', and the record keeps its maintenance link to "Brake Inspection"
--      (schedule 78125949…): NTB did check the brakes, so the 7,500-mi interval still counts from
--      08/12/2026.
--   2. Fix the VIN typo in the visit notes in place (replace()), so nothing else in the notes changes.
--   Each UPDATE checks the current value, so re-running the file changes nothing.
--
-- ROLLBACK
--   UPDATE service_records
--   SET    title = 'Inspection - Brakes, Shocks, Battery & TPMS - No issues reported', notes = NULL
--   WHERE  id = '4aa34185-ef9e-4e6d-b8ab-c59f39372c97';
--   UPDATE service_visits
--   SET    notes = replace(notes, '1GNSKKKC2FR737038', '1GNSHKKC2FR737038')
--   WHERE  id = '7bdcbfce-47a9-4366-bf31-e01f62251886';

BEGIN;

-- 1. Service record: courtesy check, no results listed
UPDATE service_records
SET    title = 'Courtesy inspection - Brakes, Shocks, Battery & TPMS (no results listed)',
       notes = '$0 courtesy check lines on the NTB receipt (Check brakes, Check shocks, Verify battery life). '
            || 'Page 1 lists no findings and ends "CONTINUED..."; page 2 was not uploaded. '
            || 'Retitled 2026-12-13: it was "...No issues reported", which the receipt does not say.'
WHERE  id = '4aa34185-ef9e-4e6d-b8ab-c59f39372c97'
  AND  title = 'Inspection - Brakes, Shocks, Battery & TPMS - No issues reported';

-- 2. Visit notes: VIN typo (SHKKC -> SKKKC)
UPDATE service_visits
SET    notes = replace(notes, '1GNSHKKC2FR737038', '1GNSKKKC2FR737038')
WHERE  id = '7bdcbfce-47a9-4366-bf31-e01f62251886'
  AND  notes LIKE '%1GNSHKKC2FR737038%';

-- Check: new title/note, VIN matches the vehicle, brake-inspection link intact
SELECT r.title,
       r.notes,
       position(veh.vin IN v.notes) > 0                         AS visit_vin_matches_vehicle,
       EXISTS (SELECT 1 FROM maintenance_fulfillments mf
               WHERE mf.service_record_id = r.id
                 AND mf.maintenance_schedule_id = '78125949-87fb-4a3e-8571-1da9446d8fe2') AS brake_inspection_link
FROM   service_records r
JOIN   service_visits  v   ON v.id = r.visit_id
JOIN   vehicles        veh ON veh.id = r.vehicle_id
WHERE  r.id = '4aa34185-ef9e-4e6d-b8ab-c59f39372c97';

COMMIT;
