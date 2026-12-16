# Accounts and screen basics

How to sign in, sign up, reset your password, edit your profile and sign out, plus the parts of the screen you will see everywhere: the navbar, the language switch, the help button and notifications.

[![▶ Video: Signing in and the screen layout](../assets/oroshi-guide/posters/sign-in-and-layout.en.webp)](../assets/oroshi-guide/videos/sign-in-and-layout.en.mp4)

- **Where:** the sign-in screen appears when you open the app's URL. Your profile opens from the person icon at the top right of the navbar.
- **Who can use it:** every role ([Roles and permissions](roles.md))
- **Set up first:** nothing (new accounts need an administrator's approval)

## Screen layout

### The navbar

The bar across the top is the navbar. Items from left to right are listed below; which ones you see depends on your role.

| Item | Opens | Shown to |
|---|---|---|
| **OROSHI** logo | Settings dashboard | Everyone |
| **Overview** | [Overview](quick-look.md) | Admin, VIP user, Employee |
| **Supply settings** | [Settings dashboard](settings-dashboard.md) | Everyone |
| **Supplies** | [Supplies](supplies.md) | Everyone |
| **Orders** | [Orders](orders.md) | Everyone |
| **Order search** | [Order search](order-search.md) | Everyone |
| **Payments** | [Payments](payments.md) | Admin, VIP user |

On the right side:

| Button | What it does |
|---|---|
| 🇯🇵 / 🇬🇧 | Switches the display language to Japanese or English. The current language's button looks pressed. |
| **?** | Help. Opens the guide page for the screen you are on. |
| **Setup** (checklist) | Appears only while first-time setup is unfinished. The badge counts the unfinished steps. See [Setup wizard](onboarding.md). |
| Sign-out icon (circle with an up-right arrow) | Signs you out. Hover to see "Log out". |
| Person icon | Opens your profile (account settings). Hover to see your email address and username. |

> [!NOTE]
> **Orders** and **Order search** appear for every role, but only Admins, VIP users and Employees can view orders. Suppliers and Users get an error page if they open them ([Roles and permissions](roles.md)).

On narrow screens (phones), the menu collapses. Tap the button at the top right to open it.

### Switching the language

Click 🇯🇵 for Japanese or 🇬🇧 for English. Your browser remembers the choice, so the next page you open uses the same language. On another browser or device, choose again.

### The help button (?)

Click **?** at the top right of the navbar (tooltip "Help"). The in-app Help Center opens the page that explains the screen you are on. Screens without a dedicated page open the guide's home page.

### Notifications (flash messages)

The result of an action such as saving or deleting appears as a notification at the top right of the screen.

| Color | Meaning | Disappears after |
|---|---|---|
| Green | Success (for example "Step completed!") | About 3 seconds |
| Red | Error or warning (for example "You do not have access to that page.") | About 4 seconds |

Notifications fade out on their own. Click **×** to close one right away.

### The job messages bar

The thin strip just below the navbar is reserved for progress messages from long-running tasks, such as creating invoices or sending email. It needs extra setup in the system that hosts Oroshi; where that is not set up, the strip stays empty.

### The footer

The bottom of every page shows the copyright notice and links to the **Privacy policy** and **Terms of service**. Both pages open without signing in.

## How to sign in

1. Open the app's URL. The sign-in screen appears.
2. In the first box (placeholder "ユーザー名またはメールアドレス", username or email), enter your **username or email address**. Either works, and upper/lower case does not matter.
3. Enter your password in the second box (placeholder "パスワード").
4. To stay signed in on this device next time, check **Remember me**.
5. Click **ログイン** (Sign in). The settings dashboard opens, or the screen you were trying to reach.

> [!NOTE]
> The sign-in screen is shown in Japanese even when English is selected. If first-time setup is not finished, the [setup wizard](onboarding.md) opens automatically after you sign in.

## How to sign up

1. Click **サインアップ** (Sign up) below the sign-in form, or **Sign up** in the navbar.
2. Fill in the form.

| Field | What it means | Required | Example |
|---|---|---|---|
| **Username** | The name you sign in with. Only letters, digits, `_` (underscore) and `.` (period). Must be unique; names that differ only in case count as the same. | Yes | `tanaka.k` |
| **Email** | Where confirmation and password-reset emails go. Must be unique. | Yes | `tanaka@example.jp` |
| **Password** | At least 6 characters ("6 characters minimum"). | Yes | — |
| **Password Confirmation** | Type the password again. | Yes | — |

3. Click **サインアップ** (Sign up). If something is wrong, the errors appear in a red box above the form.
4. A confirmation email arrives at the address you entered. Click the link in it to confirm your address.
5. Wait for an administrator to approve your account and set your role (next section).

> [!IMPORTANT]
> The confirmation link expires (after 3 days with the standard settings). If it has expired or never arrived, resend it with **確認メールが届けなった場合** (didn't receive the confirmation email) on the sign-in screen. See [Resending the confirmation email](#resending-the-confirmation-email).

## Waiting for approval

New accounts are created **unapproved**, with the **User** role. Until an administrator approves the account, you cannot use the work screens, and this message appears:

> Please wait until this account has been approved.

Approval and roles are set by your system administrator; Oroshi's screens have no approval or role controls. When you ask for approval, give the administrator your **Username** and **Email** ([Roles and permissions](roles.md#how-roles-are-assigned)).

## Resending the confirmation email

1. On the sign-in screen, click **確認メールが届けなった場合**. The "メール確認を再送信" (resend confirmation) screen opens.
2. Enter your registered address in **Email**.
3. Click **メール確認を再送信**. A new confirmation email arrives.

## If you forget your password

1. On the sign-in screen, click **パスワードを忘れた場合** (forgot password). The **Forgot your password?** screen opens.
2. Enter your registered address in **Email** and click **Send me reset password instructions**.
3. Open the link in the email you receive.
4. On **Change your password**, enter a **New password** (at least 6 characters) and **Confirm your new password**, then click **Change my password**.
5. Sign in with the new password.

> [!NOTE]
> Account locking is not used. Wrong passwords never lock the account, so there is no "unlock" step.

## How to edit your profile

1. Click the person icon at the top right of the navbar. The "ユーザーアカウント編集" (edit account) screen opens.
2. Change what you need.

| Field | What it means | Required |
|---|---|---|
| **Email** | The address you sign in and receive mail with. | Yes |
| **Password** | A new password (at least 6 characters). Leave blank to keep the current one (hint "変更したくない場合は入力なし"). | No |
| **Password Confirmation** | The new password again. | Only when changing the password |
| **Current password** | Required for every change, to confirm it is you. | Yes |

3. Click **更新** (Update).

> [!NOTE]
> You cannot change your username here. Ask an administrator if it needs to change.

## How to sign out

Click the sign-out icon at the top right of the navbar (tooltip "Log out"). You return to the sign-in screen. Always sign out on shared computers.

## On the demo site (oroshi.moab.jp)

The public demo does not use usernames or passwords.

1. Go to the demo from the landing page. The **Choose a Demo Account** screen opens.
2. On the card for the role you want to try (Admin, VIP User, Employee, Supplier, User), click **Login as …**.
3. A blue **Demo mode** bar appears at the top, with the remaining time next to **Time left**.

- A demo session ends automatically after 5 minutes (or earlier, at the hourly demo-data reset on the hour). In the last minute the timer turns yellow; at zero you return to the landing page.
- **Sign in as another user** in the bar returns you to the role picker. **Log out** ends the demo.
- Demo accounts cannot change their email, username or password.

## Tips and gotchas

- **Can't sign in:** check your username or email and your password. You also cannot sign in before confirming your email address. See the [FAQ](faq.md).
- **Some account screens stay in Japanese or English:** parts of the sign-in, sign-up and password screens do not change with the language switch.
- **The language reverts:** the choice is stored per browser. Clearing your browser's cookies brings back the default, Japanese.

## Related pages

- [Roles and permissions](roles.md)
- [Setup wizard](onboarding.md)
- [Overview](quick-look.md)
- [FAQ](faq.md)
