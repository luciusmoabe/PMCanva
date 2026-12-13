create or replace function public.enforce_note_lock()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if public.project_is_locked(old.project_id)
    or public.block_is_locked(old.project_id, old.block_key) then
    raise exception 'Approved project or block cannot be modified';
  end if;
  if new.project_id is distinct from old.project_id
    or new.block_key is distinct from old.block_key
    or new.created_by is distinct from old.created_by then
    raise exception 'Note project, block, and creator cannot be changed';
  end if;
  return new;
end;
$$;

revoke all on function public.enforce_note_lock() from public;

drop trigger if exists enforce_note_lock on public.notes;
create trigger enforce_note_lock
  before update on public.notes
  for each row execute function public.enforce_note_lock();

drop policy if exists "notes_update_editor" on public.notes;
create policy "notes_update_editor"
  on public.notes for update
  to authenticated
  using (
    public.is_org_editor(public.project_organization_id(project_id))
    and not public.project_is_locked(project_id)
    and not public.block_is_locked(project_id, block_key)
  )
  with check (
    public.is_org_editor(public.project_organization_id(project_id))
    and not public.project_is_locked(project_id)
    and not public.block_is_locked(project_id, block_key)
  );
