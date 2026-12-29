alter table public.site_settings
  add column if not exists custom_rug_base_price_cents integer,
  add column if not exists custom_rug_rate_cents_per_height_cm integer;

update public.site_settings
set
  custom_rug_base_price_cents = case
    when custom_rug_base_price_cents >= 0 then custom_rug_base_price_cents
    else 24900
  end,
  custom_rug_rate_cents_per_height_cm = case
    when custom_rug_rate_cents_per_height_cm > 0 then custom_rug_rate_cents_per_height_cm
    else 420
  end
where id = 'global';

alter table public.site_settings
  alter column custom_rug_base_price_cents set default 24900,
  alter column custom_rug_base_price_cents set not null,
  alter column custom_rug_rate_cents_per_height_cm set default 420,
  alter column custom_rug_rate_cents_per_height_cm set not null;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'site_settings_custom_rug_base_price_check'
      and conrelid = 'public.site_settings'::regclass
  ) then
    alter table public.site_settings
      add constraint site_settings_custom_rug_base_price_check
      check (custom_rug_base_price_cents >= 0);
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conname = 'site_settings_custom_rug_rate_check'
      and conrelid = 'public.site_settings'::regclass
  ) then
    alter table public.site_settings
      add constraint site_settings_custom_rug_rate_check
      check (custom_rug_rate_cents_per_height_cm > 0);
  end if;
end
$$;

comment on column public.site_settings.custom_rug_base_price_cents is
  'Opłata bazowa dla własnego dywanu w groszach';

comment on column public.site_settings.custom_rug_rate_cents_per_height_cm is
  'Stawka własnego dywanu za centymetr wysokości w groszach';
