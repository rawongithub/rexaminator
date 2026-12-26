# Rexaminator

![Ruby exam simulator – Test your Ruby skills.](doc/banner.png)

Ruby practice exams built with Ruby 3.4.13 and Rails 8.1. The public interface
and admin panel use server-rendered HTML, CSS and vanilla JavaScript.

## Local setup

Install Ruby and Bundler, then run these commands from the project directory.

```sh
bundle install
test -f config/database.yml || cp config/database.yml.sample config/database.yml
bin/rails db:prepare
bin/rails server
```

Open [the exam simulator](http://localhost:3000).

## Question bank

`db/questions.yml` contains 107 questions targeting Ruby 4.1, including 49
expression exercises. The SQL dump is archival.
A fresh database loads the bank during setup. To extend an existing database, run

```sh
bin/rails db:migrate db:seed
```

Append generated or hand-written questions in the same YAML format. Use a new
permanent key, one or more category names from the top-level list, a body,
four distinct answer strings with boolean `correct` flags, and an explanation
in `comment`. Mark all correct answers. Quote Ruby snippets and wrap them in
`@` for display. Check each exercise against the intended Ruby version.
Update the expected counts in the bank tests when expanding the collection.

The importer adds missing keys in a transaction. It links older records by
prompt and answer texts regardless of order. Previously edited texts may
prevent a match on the first import. Corrections with a `previous_digest` apply only when the stored prompt,
ordered answers and correctness flags match a listed previous version.
Use a list of digests for multiple revisions. Corrections can remove an obsolete
category with `removed_category` and fill missing explanations. A stored comment
is replaced only when its SHA-256 matches `previous_comment_digest`.
The importer keeps question and answer IDs and activation settings intact. Edit existing records in the admin panel and mirror
shared corrections in YAML for fresh installs. Deactivate unwanted questions
to keep them disabled across imports. Deleted bank entries return on reseeding.

## Administration

For [admin access](http://localhost:3000/admin), set `ADMIN_PASSWORD` in the
server environment before starting Rails. Login defaults to `admin` and can be
changed using `ADMIN_LOGIN`. Login is disabled without a password. Sessions
expire after an hour. Development email goes to files in `tmp/mails`.

## Verification

```sh
bin/rails test
bin/rails zeitwerk:check
```

Review new Ruby expressions before testing. The bank test runs expression
examples from the repository in a Ruby subprocess. By default it uses the app
interpreter and skips examples requiring a newer `minimum_ruby`. To verify all
examples, run `BANK_RUBY=/path/to/ruby-4.1/bin/ruby bin/rails test`.

Keep the test database separate from development and production.

## Existing installations and production

Back up PostgreSQL and test the upgrade on a copy first. Keep your existing
database.yml or set DATABASE_URL to the PostgreSQL connection URL. Run
`RAILS_ENV=production bin/rails db:migrate` against the existing database.
Do not reload the schema or the SQL dump over existing records. Old Rails 3
sessions will be invalidated. Review any pending legacy delayed jobs before
starting workers.

Configure HTTPS, SECRET_KEY_BASE, DATABASE_URL, ADMIN_PASSWORD and APP_HOST
(the public hostname). Set MAIL_FROM and ADMIN_EMAIL for feedback notifications.
Configure a local SMTP relay or adapt the Action Mailer SMTP settings in
config/environments/production.rb. Run both processes with the same environment.

```sh
RAILS_ENV=production bin/rails server
RAILS_ENV=production bin/rails jobs:work
```
