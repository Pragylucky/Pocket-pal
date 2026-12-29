# Pocket Pal privacy and local data

Pocket Pal works offline without an account. The app stores spending, income, notes, ratings, names you enter for friends, shared bills, groups, settlements, monthly budgets, category limits, savings goals and their manually entered progress, theme settings and Pip preferences in a local SQLite database. It does not connect to banks, read SMS, monitor notifications or upload the ledger to a Pocket Pal server. It includes no advertising or analytics SDK.

## Files and links

- A manual JSON backup includes the ledger, friends, ratings and settings. New exports omit removed transactions and their linked ratings and shares. Older files may contain them. The file is unencrypted. Anyone who can open it can read it.
- A spending report CSV contains active purchases, income, your share of split bills, notes and ratings. It is also unencrypted and intended for private spreadsheet analysis.
- Choose a private destination in the system file picker. If you choose a cloud folder, the provider can sync the exported file. Removing Pocket Pal leaves exported files wherever you saved them.
- Restoring replaces your current ledger. An older backup can bring back entries you removed later. CSV import adds purchases and income after you review them.
- The paste button reads copied text only when you tap it in the expense form. It extracts rupee amount candidates locally and asks you to choose. The original text is not stored or transmitted.
- On Android, choosing Pocket Pal in another app’s plain-text share sheet delivers that text to Pocket Pal once. The app extracts labelled rupee amount candidates locally, asks you to choose one, and opens an editable expense form. Nothing is saved until you tap Save. The original shared text is held in memory only and is not stored or transmitted. Pocket Pal does not register for shared images, files, SMS, or notifications.
- Copying a split breakdown places its original shares, participant names and bill note on your device clipboard. Review the preview before copying it into another app.
- Theme JSON contains appearance settings and a theme name. Avoid putting private details in the name.
- Opening a Student Perks link sends you to another site in an external app. That site has its own privacy practices. Pocket Pal does not attach transaction data to the link.

## Device storage

The app relies on the device sandbox and operating system for storage protection. It has no separate database password. Android builds request that automatic backups be disabled and exclude the database from platform backup and transfer rules. Device transfer tools can behave differently across manufacturers. On iOS the app uses the standard app documents directory, so device backups may include the database.

Deleting an expense hides it from totals and history and allows undo. It does not immediately erase the database row. To remove the whole local ledger, clear app storage on Android or delete the app on iOS. Separately remove exported copies and review your device backup settings if needed.

Use sample records in test builds. Report issues through GitHub without posting real ledgers, payment details or screenshots containing personal information.
