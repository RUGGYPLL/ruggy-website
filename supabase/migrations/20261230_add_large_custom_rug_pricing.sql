alter table public.site_settings
  add column if not exists custom_rug_large_area_threshold_cm2 integer,
  add column if not exists custom_rug_large_area_surcharge_cents integer;

update public.site_settings
set
  custom_rug_large_area_threshold_cm2 = case
    when custom_rug_large_area_threshold_cm2 > 0 then custom_rug_large_area_threshold_cm2
    else 100000
  end,
  custom_rug_large_area_surcharge_cents = case
    when custom_rug_large_area_surcharge_cents >= 0 then custom_rug_large_area_surcharge_cents
    else 0
  end
where id = 'global';

alter table public.site_settings
  alter column custom_rug_large_area_threshold_cm2 set default 100000,
  alter column custom_rug_large_area_threshold_cm2 set not null,
  alter column custom_rug_large_area_surcharge_cents set default 0,
  alter column custom_rug_large_area_surcharge_cents set not null;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'site_settings_custom_rug_large_area_threshold_check'
      and conrelid = 'public.site_settings'::regclass
  ) then
    alter table public.site_settings
      add constraint site_settings_custom_rug_large_area_threshold_check
      check (custom_rug_large_area_threshold_cm2 > 0);
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conname = 'site_settings_custom_rug_large_area_surcharge_check'
      and conrelid = 'public.site_settings'::regclass
  ) then
    alter table public.site_settings
      add constraint site_settings_custom_rug_large_area_surcharge_check
      check (custom_rug_large_area_surcharge_cents >= 0);
  end if;
end
$$;

comment on column public.site_settings.custom_rug_large_area_threshold_cm2 is
  'Próg pola dla formatu wielkogabarytowego w centymetrach kwadratowych';

comment on column public.site_settings.custom_rug_large_area_surcharge_cents is
  'Stała dopłata za format wielkogabarytowy w groszach';
