# Instagram Non-Followers Checker (Browser Console Script)

A lightweight, client-side JavaScript snippet to find out which accounts you follow on Instagram that do not follow you back. It runs directly inside your browser's Developer Console using your active session—requiring **no third-party logins**, **no browser extensions**, and **no waiting days for an Instagram data export**.

---

## How It Works

1. Reads your numeric `ds_user_id` directly from your active browser session cookie.
2. Queries Instagram's internal `/api/v1/friendships/` endpoints in batches of 50 users.
3. Includes a built-in `1000ms` (1-second) delay between paginated requests to avoid rate limits.
4. Compares your `following` list against your `followers` list in memory and outputs the difference as a clean table in the console.

---

## Step-by-Step Usage

### Step 1: Open Instagram on Desktop
Log in to your Instagram account on a desktop browser (Chrome, Brave, Edge, or Firefox) and navigate to your profile page (`https://instagram.com`).

### Step 2: Open Developer Console
* **Windows / Linux:** Press `F12` or `Ctrl + Shift + J`
* **macOS:** Press `Cmd + Option + J`
* Alternatively, right-click anywhere on the page, select **Inspect**, and switch to the **Console** tab.

### Step 3: Enable Pasting (If Prompted)
Modern browsers block pasting code into the console by default to prevent Self-XSS attacks.
1. Click next to the `>` prompt at the bottom of the Console.
2. Type `allow pasting` manually and press **Enter**.

### Step 4: Run the Script
Copy the entire code block below, paste it into the Console, and press **Enter**:

```javascript
(async () => {
  const delay = ms => new Promise(res => setTimeout(res, ms));
  const headers = { "x-ig-app-id": "936619743392459" };
  
  const userIdMatch = document.cookie.match(/ds_user_id=(\d+)/);
  if (!userIdMatch) {
    console.error("User ID not found. Please refresh the page and try again.");
    return;
  }
  const userId = userIdMatch[1];

  console.log("Fetching data, please wait...");

  async function fetchUsers(endpoint) {
    let users = [];
    let nextMaxId = "";
    do {
      const url = `/api/v1/friendships/\${userId}/endpoint/?count=50{nextMaxId ? `&max_id=${nextMaxId}` : ""}`;
      const res = await fetch(url, { headers });
      const json = await res.json();
      if (json.users) {
        json.users.forEach(u => users.push(u.username));
      }
      nextMaxId = json.next_max_id || "";
      await delay(1000);
    } while (nextMaxId);
    return users;
  }

  const followers = await fetchUsers("followers");
  const following = await fetchUsers("following");

  const notFollowingBack = following.filter(u => !followers.includes(u));

  console.clear();
  console.log(`Following: \({following.length} \vert{} Followers:\){followers.length}`);
  console.log(`Not following back (\${notFollowingBack.length}):`);
  console.table(notFollowingBack);
})();
```

### Step 5: View the Results
Wait for the script to finish fetching all pages (roughly **15–45 seconds** depending on your follower/following count). Once complete, the console will clear and display a structured table listing every username that does not follow you back.

---

## Caveats & Notes

* **Privacy:** All execution happens locally in your browser. Zero data is sent to external servers.
* **Rate Limiting:** The script fetches 50 users per second. It is completely safe for small-to-medium accounts (under ~2,000–3,000 total connections). For very large accounts, increase `delay(1000)` to `delay(2500)` to prevent temporary HTTP `429` rate limits.
* **Ad Blockers:** If requests fail immediately with `ERR_BLOCKED_BY_CLIENT`, temporarily pause your ad blocker or tracker blocker for `instagram.com` and refresh the page.
