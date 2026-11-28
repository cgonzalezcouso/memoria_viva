-- Privilegios de tabla para las funciones del día a día.
-- RLS sigue limitando qué filas ve cada usuario.

grant select, insert, update, delete on public.routine_templates to authenticated;
grant select, insert, update, delete on public.routine_day_generations to authenticated;
grant select, insert, update, delete on public.medication_intakes to authenticated;
grant select, insert, update on public.caregiver_alerts to authenticated;
grant select, insert, delete on public.daily_notes to authenticated;
grant select, insert, update, delete on public.appointments to authenticated;
grant select, insert, update, delete on public.help_contacts to authenticated;
