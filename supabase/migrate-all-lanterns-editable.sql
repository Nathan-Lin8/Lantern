-- Lantern Wall: visitors can draw on, write on and recolor EVERY lantern from the iPad, not just the main one.
-- Supabase dashboard -> SQL Editor -> New query -> paste this whole file -> Run. Safe to run again.
-- Run after migrate-main-lantern.sql.
--
-- What it does:
--   - set_lantern_color / set_lantern_image accept any lantern
--   - drawings can be uploaded for any lantern
--   The `interactive` column stays: it now marks the featured main lantern (the one the iPad points people to
--   and that sits big in the middle), not the only editable one.

drop policy if exists "lantern pngs can be uploaded" on storage.objects;
create policy "lantern pngs can be uploaded" on storage.objects
  for insert to anon, authenticated
  with check (
    bucket_id = 'lanterns' and name ~ '^lantern-[0-9]+/[0-9]+\.png$'
    and exists (select 1 from public.lanterns l where 'lantern-' || l.id = split_part(name, '/', 1))
  );

create or replace function public.set_lantern_color(p_id int, p_color text, p_code text default null)
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if not exists (select 1 from public.lanterns where id = p_id) then
    raise exception 'There is no lantern %.', p_id;
  end if;
  p_color := lower(coalesce(p_color, ''));
  if p_color !~ '^#[0-9a-f]{6}$' and p_color <> 'off' then
    raise exception 'Color must look like #ff8800 or off.';
  end if;
  update public.lanterns set color = p_color, updated_at = now() where id = p_id;
end;
$$;

-- p_path = the uploaded file's path, or null to remove the drawing
create or replace function public.set_lantern_image(p_id int, p_path text, p_code text default null)
returns void
language plpgsql security definer set search_path = public
as $$
begin
  if not exists (select 1 from public.lanterns where id = p_id) then
    raise exception 'There is no lantern %.', p_id;
  end if;
  if p_path is not null and p_path !~ ('^lantern-' || p_id || '/[0-9]+\.png$') then
    raise exception 'That image does not belong to lantern %.', p_id;
  end if;
  update public.lanterns set image_path = p_path, updated_at = now() where id = p_id;
end;
$$;

grant execute on function public.set_lantern_color(int, text, text) to anon, authenticated;
grant execute on function public.set_lantern_image(int, text, text) to anon, authenticated;

notify pgrst, 'reload schema';
