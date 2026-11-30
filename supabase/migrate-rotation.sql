-- Lantern Wall: let projector calibration save each lantern's turn (rotation).
-- save_positions used to keep only x, y, w, h; this version also keeps r (degrees, clockwise from the front).
-- Run once in the Supabase SQL editor (after migrate-main-lantern.sql). Safe to run again.
-- Nothing else changes: existing positions are kept and simply count as not turned.

create or replace function public.save_positions(p_rows jsonb, p_code text, p_mirror boolean default null)
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if not public.check_access(p_code, 'admin') then
    raise exception 'That admin code is wrong.';
  end if;
  update public.lanterns l
     set proj = jsonb_build_object('x', (r.proj->>'x')::float, 'y', (r.proj->>'y')::float,
                                   'w', (r.proj->>'w')::float, 'h', (r.proj->>'h')::float,
                                   'r', coalesce((r.proj->>'r')::float, 0)),
         updated_at = now()
    from jsonb_to_recordset(p_rows) as r(id int, proj jsonb)
   where l.id = r.id;
  if p_mirror is not null then
    insert into public.lw_display (id, mirror_x, updated_at) values (1, p_mirror, now())
    on conflict (id) do update set mirror_x = excluded.mirror_x, updated_at = now();
  end if;
end;
$$;
