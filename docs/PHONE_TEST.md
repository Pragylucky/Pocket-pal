# Pocket Pal phone test

Use a fresh test profile and fictional data. Export anything important before changing builds. Debug builds from different runners can have different signing keys. If Android rejects an update, keep the installed app until you have saved a copy of its data.

## Start offline

1. Turn on airplane mode, launch Pocket Pal and set the monthly budget to ₹5,000.
2. Record ₹6,000 of income. Today should show ₹0 spent and ₹5,000 left.
3. Add ₹42.75 for food by UPI. Select Stress and then Regret / impulse.
4. Tap the replay arrow, pick that purchase and save again. Skip the rating. Today should show ₹85.50 spent and ₹4,914.50 left. All activity should show one entry under Regret.
5. Rate the second purchase with the same reason and rating. Insights should now show two Stress regrets. Change one to Neutral. The repeated trigger should disappear.

## Share and settle

1. Add Ana and Dev, save them as Room 203, then tap the group. Record ₹100.01 split equally with you paying. With You, Ana and Dev in that order, your shares are ₹33.34, ₹33.34 and ₹33.33.
2. Today should show ₹118.84 spent and ₹4,881.16 left. Splits should show ₹66.67 owed to you.
3. Record ₹10 received from Ana. Check ₹56.67 is now owed. Remove that settlement and tap Undo. The balance should return to ₹56.67.
4. Remove Dev from the saved group. Dev should still owe ₹33.33 on the older bill. Reopen the bill and confirm all three original participants remain.

## Check files and recovery

1. Set Pip to Cheeky and apply Moonlit Academy. Export a JSON backup to a private local folder.
2. Add ₹10 and switch themes. Preview the backup, cancel, and confirm your new entry stays.
3. Restore the backup and reopen the app. Confirm ₹118.84 spent, ₹56.67 owed, the saved group, one regret, Cheeky and Moonlit Academy.
4. Preview [the CSV sample](pocket-pal-example.csv). Cancel first. Then import once and preview again. Both rows should be skipped the second time. The sample uses January 2026 dates.
5. Check All activity for those January purchases. A search for Chai should find the ₹45.50 expense.
6. In Insights, set a January Food category limit of ₹100. Add or edit a food purchase and check the category progress and over-limit amount. Confirm February has no Food limit until you set one. Export a backup, remove the January limit, restore, and confirm it returns.

## Check motion and accessibility

- In Pip studio, select only Space facts and tap Another fact several times. Confirm the topic choice returns after closing and reopening the studio, and that the same fact does not immediately repeat. Then restore the topics you want.
- Turn on the device’s reduced motion setting. Visit Pip, tap each action and check the poses remain readable without continuous motion. Try the same with theme motion at zero.
- Return motion to normal. Test a large expense, then income. Pip should react once on Today and return to studying. The studio deliberately loops scenes.
- In Pip Studio, watch the full Study, Money in and Big bill cycles against the [approved motion reference](media/pip-motion-reference.gif). Study should bring in books and laptop before the speech bubble; Money in should jump with rupee and sparkle particles; Big bill should show a receipt, surprised face and tumble. Tap every scene button on a small screen, and check that icons and labels are readable without missing glyphs.
- Enlarge system text, open the keyboard, and check that Save, Skip and Undo remain reachable. Scroll to the last transaction and check its menu.
- Time five ordinary purchases from tapping Add expense to seeing Saved. Record the median and any missed taps. The target is under five seconds. Use a release or profile build for final animation performance testing.
- Apply Sticker Zine, open Add expense, enter `42.75` using its on-screen pad, delete and re-enter the last digit, then save using the button above the category choices. Check the selected category and payment method shown on that button. Repeat with system reduced motion and with theme motion at zero; the amount must remain readable and usable.
- On a compact phone, scroll the Sticker Zine expense sheet to change category, payment, date and note. Confirm the save button updates its category and payment label before you save. Also open Money in and monthly budget to check their Sticker Zine pads.
- In Sticker Zine, tap each bar of the last-seven-days chart to inspect its exact personal-spending total. Add a split bill, check that only your own share appears on its day, then edit the bill date and confirm the chart moves that share. No-spend days should show zero. Test the chart with large system text.
- Set Food and Travel category limits, return to Sticker Zine Today, and check that both meters show the current month's personal spending. Cross a limit, check its over-limit label, then remove a limit and confirm its meter disappears. With no limits set, the card should offer a path to create one.
- On Sticker Zine Today, tap the quick-stat tiles. Check that Today matches the final bar of the seven-day chart, no-spend days counts zero-spend days in that period, and top category opens Insights. Try a narrow phone with larger system text; the tiles should stack without clipping.
- Create a ₹10,000 savings goal, set saved progress to ₹1,250, and check the Today Sticker Zine preview and Goals screen show 12.5%. Confirm spending totals do not change. Back up, remove the goal, restore, and confirm it returns. Try goal entry with reduced motion and large text.

## Check Android text sharing

1. In another app, share plain text such as `Paid ₹42.75 at campus cafe` to Pocket Pal. On a cold launch and with Pocket Pal already open, confirm it asks you to choose ₹42.75 and then opens an editable expense form.
2. Cancel from the amount chooser and check that nothing was added. Try two labelled rupee amounts and confirm you can select the correct one. Try text without `₹`, `INR` or `Rs`; the app should let you enter an amount manually.
3. Save a shared amount only after reviewing category, method and date. Check that the original shared message and sender details do not appear in the ledger or backup.

When reporting a problem, include the phone model, OS, build commit, theme, steps and expected versus observed result. Use fictional data in screenshots.
