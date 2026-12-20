# CalvitosGuild

## 1.5.0
- New **Banco** tab (under Hermandad): money history with totals deposited and withdrawn per person, and item history showing who leaves and takes what. It is filled in when someone with the addon opens the guild bank, and shared with the guild.

## 1.4.0
- New **Raids** tab: raid order and boss strategies (Onyxia, The Barrow Deeps, Hyjal Summit). Umbrinoth and The Wild King are still marked PENDING.
- The tabs are now a **side menu** grouped into Hermandad, Oficios, Aventura and Addon; the window is wider so the tables keep their size.
- Raid, boss and ability names are in Spanish.
- New **Chat** tab: guild chat inside the window, keeps the last 100 messages and lets you write.

## 1.3.1
- Experimental: `/cg bancolog` tests whether the guild bank log can be read (no tab yet).

## 1.3.0
- **Alts:** the addon now knows which characters belong to the same account. Members shows "Main (+N)" / "Alter de X", a **Solo mains** filter and the alts in the tooltip, and search finds a player by any of their characters. Set your main with `/cg main`; `/cg alters` stops sharing. Guild notes like "Alt de X" are understood too.
- Fixed the level-up alert showing twice.

## 1.2.1
- Clicking a member to whisper or invite now uses the first name **and surname**.
- Level-up alerts show as they happen, without having to open the window.
- Tables in Members, Professions, Orders (open and history) and Suggestions can be sorted by clicking a column title.

## 1.1.1
- Fixed the **Suggestions** tab not showing up in 1.1.0.

## 1.1.0
Changes suggested by the guild.
- Every tab, notice and the roulette now shows the character's first name **and surname**.
- The **Professions** filter now matches **Members**: "Conectados" first (and selected), then "Todos".
- The minimap button now sits on the edge of the minimap whatever its size, instead of in the middle of the map.
- **Anyone** in the guild can delete a suggestion (with a confirmation). The author is told who deleted it.
- Rankings are laid out in 3 columns so full names fit.

## 1.0.0
First complete version.
- New **Suggestions** tab: guild members can post ideas to improve the addon and vote for the ones they like. Suggestions only travel through the guild channel, so only your guild sees them.
- `/cg sugerencias` opens it, `/cg sugerencia <text>` posts one.
- Orders: whoever offered to make an order can now close it with "Ya lo envié" once it's mailed. It disappears for everyone and the requester gets a notice to check their mail.
- Orders: closing your own order asks who made it, with a guild dropdown (people who offered come first) that allows picking several. Picking nobody marks it as cancelled.
- Orders: new **History** filter with the last 30 days: who asked, who made it, the text, opened and closed dates, and how long it took. Delivered, cancelled and expired orders are told apart. Filter by all or your own, and re-post any order with one click.
- Rankings: new **Top crafters** card (orders delivered in the last 30 days). The rankings page now scrolls.
- Round dots, medals and the window logo now render as circles instead of squares.
- The roulette warns when the group has more than 10 people (only the first 10 take part).
- Cleanup: one shared listener for all addon messages, no duplicated code, and fixed typos in `/cg ayuda`.

## 0.9.0
- New casino roulette: 36 numbers in European wheel order, one color per group member, alternating around the wheel, with a legend of who owns each color.
- When the numbers don't divide evenly, the leftover pockets are green: landing there re-spins. Everyone keeps the same odds.
- The question you pass becomes the roulette title: `/cg ruleta ¿A quién le tocará el cofre?`
- `/cg ruleta prueba` shows a demo spin without being in a group.

## 0.8.1
- Fixed the "action blocked" warning on login: fall deaths are now detected without the combat log, and the alert shows the approximate fall height.
- If the game ever blocks an action, the addon now prints which one in chat.

## 0.8.0
- New **Orders** tab: request crafts from any profession; crafters get notified and can answer "I can make it".
- Group **roulette** (`/cg ruleta [reason]`): picks a random group member with a synced spinning animation.
- **Fall death alerts**: when a guild member dies from falling, everyone with the addon sees a funny on-screen message.
- Rankings show top 5 plus your own position.
- "Most lethal" uses world honorable kills only (no battlegrounds); "Clumsiest" uses deaths from falling.
