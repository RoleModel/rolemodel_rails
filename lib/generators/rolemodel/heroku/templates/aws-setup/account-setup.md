# AWS account setup

Each client has their own AWS account and pays AWS directly. A person does these steps; AWS signup needs a card, a phone check and a CAPTCHA, so no script can.

**Use the advanced signup, not the new one.** AWS's newer signup (a settings page with Projects, Team and Billing) puts the account in an AWS-run organization that blocks IAM console passwords, and its team members can't touch billing. That leaves no way for the client to manage their own card.

## If RoleModel creates the account

1. Sign up at https://signin.aws.amazon.com/signup with a project alias on the team's shared IT inbox (`<it inbox>+<project>@<your domain>`). Account name: the client's name. Contact name: RoleModel Software. Phone: the team's shared 2FA number. Signup always asks for a card, so **do this on a call with the client and have them enter their company card**. Don't put in a RoleModel card to swap out later: the client should be billed from day one.
2. Save the root login in the project's 1Password vault. Turn on MFA for root and store the MFA in 1Password too.
3. Check that the card is in a company name, not a person's: an account has been suspended before when an employee's card was cancelled.
4. As root, open **Account**: turn on **IAM user and role access to Billing information**, and set the **Billing** alternate contact to the client's accounts-payable email so invoices and payment problems reach them.
5. In IAM, create a managed policy named exactly `app-boundary` from `app-boundary-policy.json` in this folder. It caps what any app user the script creates can ever do, so the provisioning user can't hand itself more power through a new user.
6. In IAM, create a user `rolemodel-provisioning` with no console access. Attach `provisioning-policy.json` as an inline policy, with `ACCOUNT_ID` replaced by the 12-digit account ID. Create an access key and store it in 1Password.
7. Set a budget alert under **Billing → Budgets** (a monthly cost budget with an email to the project's IT inbox alias).

## If the client creates the account

Ask the client to:

1. Create the account under their own company card.
2. Create the `app-boundary` managed policy and the `rolemodel-provisioning` user exactly as in steps 5–6 above, create an access key, and share it through 1Password.
3. Optionally invite the project's IT inbox alias as a console user, read-only.

## Then

Add the provisioning key as a named profile on your machine:

```bash
aws configure --profile <project>
```

Use region `us-east-1` unless the client needs another. Then:

1. `aws-setup billing <project> --apply` makes the client's billing login. Send them the sign-in URL, username and temporary password from `~/.aws-setup/<project>-billing.env` through 1Password. They change the card themselves from then on.
2. `aws-setup s3` and `aws-setup ses` (see SKILL.md).

## When the project ends

Run `aws-setup teardown-check`. SES dedicated IPs cost about $25 a month each whether or not you send, and they keep billing after a project closes.
