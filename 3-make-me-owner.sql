-- Makes you the owner of the app. Replace the email below with the one you'll sign in with, then press Run.
insert into public.owners (email) values (lower('your-email@example.com'))
on conflict do nothing;
