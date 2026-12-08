---
name: aws-setup
description: Set up AWS for a Rails app during project setup — the client's AWS account, an S3 bucket for Active Storage, and optionally SES for email. Use when the user says "set up AWS", "set up S3", "set up SES", "new AWS account for <client>", "configure email sending", asks for the DNS records SES needs, or is wrapping up a project that used AWS.
---

# AWS setup

Each client has their own AWS account and pays AWS directly. RoleModel holds the root login when we create the account. All AWS changes go through the `aws-setup` script in this folder, never through raw `aws` commands. In the commands below, `<this folder>` is the folder holding this file.

## 1. Account

A person creates the account; it can't be scripted. Walk the user through [account-setup.md](account-setup.md) and stop until they confirm they have a provisioning profile configured (`aws configure --profile <project>`).

Then make the client's billing login:

```bash
AWS_PROFILE=<project> <this folder>/aws-setup billing <project>
```

It creates `<project>-billing` with only the `Billing` and `IAMUserChangePassword` policies and a temporary password the client must change. If AWS refuses the password, the account came from the new Projects/Team signup; see account-setup.md.

## 2. S3

```bash
AWS_PROFILE=<project> <this folder>/aws-setup s3 <project> staging --origins https://<staging host>
```

Read the dry run back to the user, then re-run with `--apply`. Repeat for `production`. Each environment gets its own bucket and its own user that can only reach that bucket.

Then in the app, `config/storage.yml`:

```yaml
amazon:
  service: S3
  access_key_id: <%= ENV["S3_ACCESS_KEY_ID"] %>
  secret_access_key: <%= ENV["S3_SECRET_ACCESS_KEY"] %>
  region: <%= ENV["S3_REGION"] %>
  bucket: <%= ENV["S3_BUCKET_NAME"] %>
```

and `config.active_storage.service = :amazon` in the deployed environments. Leaving out the region raises `Aws::Errors::MissingRegionError`.

When the app gets a new domain, re-run `s3` with the full list of origins; it replaces the CORS rules.

## 3. SES (optional)

```bash
AWS_PROFILE=<project> <this folder>/aws-setup ses <project> production --domain <client domain>
```

Same dry run, then `--apply`. It prints DNS records. **Send them to whoever runs the client's DNS right away**: waiting on DNS is what usually blocks launch. Re-check later with `aws-setup dns <domain>` until the status is `SUCCESS`.

Things that have caught people before:

- Mail sends nothing, and SES logs nothing, until the domain is verified.
- The `from` address must be on the verified domain. Check `ApplicationMailer` and any `default from:` in config, not just one of them.
- SMTP credentials come from the script, not from IAM's "create access key" screen. A plain access key secret is not an SMTP password.
- New accounts are in sandbox mode. Request production access in the SES console before launch.
- Bounces matter: SES has paused a client's sending after a batch went to bounced addresses. Subscribe the app to the SNS topic the script prints and stop mailing addresses that bounce or complain.

App config, `config/environments/production.rb`:

```ruby
config.action_mailer.delivery_method = :smtp
config.action_mailer.smtp_settings = {
  address: ENV["SMTP_ADDRESS"],
  port: ENV["SMTP_PORT"],
  user_name: ENV["SMTP_USERNAME"],
  password: ENV["SMTP_PASSWORD"],
  domain: ENV["SMTP_DOMAIN"],
  authentication: :login,
  enable_starttls_auto: true
}
```

To tag mail with the configuration set, add `headers["X-SES-CONFIGURATION-SET"] = ENV["SES_CONFIGURATION_SET"]` in `ApplicationMailer`.

## Credentials

The script writes keys to `~/.aws-setup/<project>-<env>.env` and never prints them. Tell the user to move them into 1Password and the app's config, then delete the file. Don't read the file yourself.

## Project wrap-up

```bash
AWS_PROFILE=<project> <this folder>/aws-setup teardown-check
```

Dedicated IPs bill about $25 a month each whether or not mail goes out, and they keep billing after the project ends.

## Permissions

The project's `.claude/settings.json` should allow this script (by its full path) and deny the raw CLI:

```json
{ "permissions": {
  "allow": ["Bash(<this folder>/aws-setup:*)", "Bash(AWS_PROFILE=* <this folder>/aws-setup:*)"],
  "deny": ["Bash(aws:*)"]
} }
```

The real limit is the provisioning user's IAM policy (`provisioning-policy.json`): it can't delete anything, and any user it creates is capped by `app-boundary-policy.json`.
