-- T-037 M2 photos on climbs (PHO-01): place_id also accepts a peak, optional link to the owner's climb.
-- Limit trigger counts per place_id, so the per-place limit is per peak (all its climbs). RLS unchanged (owner-only).
alter table public.photos drop constraint photos_place_id_check;
alter table public.photos add constraint photos_place_id_check check (place_id ~ '^(place:[A-Z]{3}|peak:Q[0-9]+)$');
alter table public.photos add column climb_id uuid;
-- Composite FK: only the owner's own climb. A deleted climb keeps the photo; only climb_id is cleared (user_id is NOT NULL).
alter table public.photos add constraint photos_climb_fk foreign key (user_id, climb_id)
  references public.climbs (user_id, id) on delete set null (climb_id);
