# Selling Cove: setup guide

Cove already has everything built in:
- **7-day free trial** that starts the first time someone opens Cove (everything unlocked).
- When the trial ends, the island shows **"Your free trial has ended"** with **Buy** and **Enter license** buttons.
- **License keys** through Lemon Squeezy: activate, check, and deactivate (for moving to a new Mac).
- **Updates** page that checks your website for a newer version.

You only need to edit **one file: `CoveConfig.swift`**.

---

## 1. Lemon Squeezy (payments + license keys)

Lemon Squeezy is the store. It takes the payment, handles sales tax, emails the buyer a license key, and Cove checks that key.

> The account must be in an adult's name, so if you're under 18 a parent or guardian may need to own it and get the payouts.

1. Sign up at lemonsqueezy.com and create a **store**.
2. **Products → New product**: name **Cove**, price (for example $9.99), **single payment**.
3. On that product, turn on **License keys**. Recommended: **activation limit 2** (so one purchase = 2 Macs), **no expiry**.
4. Upload your `Cove.dmg` as the product file (see step 3 below for how to make it).
5. Copy the **checkout link** (Share → Checkout URL).
6. Open `CoveConfig.swift` and fill in:
   ```swift
   static let checkoutURL = URL(string: "PASTE YOUR CHECKOUT LINK")!
   static let priceText = "$9.99"
   static let lemonSqueezyStoreID: Int? = 12345     // Settings → Stores
   static let lemonSqueezyProductID: Int? = 67890   // number in the product's URL
   static let supportEmail = "your email"
   ```
   Store ID + Product ID make sure only keys from *your* store work.

**Testing before your store is live:** in Xcode (Debug builds only), type `COVE-DEV-TEST` into Settings → License → Activate. This lets you see the "Pro" look. It does **not** work in the version you sell.

**Testing for real:** Lemon Squeezy has a **Test mode** switch. Make a test purchase there and paste the test key into Cove.

---

## 2. Updates

1. On your website, make a file called `update.json`:
   ```json
   {
     "version": "1.1",
     "url": "https://yourwebsite.com/downloads/Cove.dmg",
     "notes": ["New: Premiere export alerts", "Fixed lyrics timing"]
   }
   ```
2. In `CoveConfig.swift`: `static let updateFeedURL: URL? = URL(string: "https://yourwebsite.com/cove/update.json")`
3. Every new release: raise the version (Xcode → target → General → **Version**), add notes to `Changelog` in `Updates.swift`, upload the new `.dmg`, and update `update.json`. Everyone's Cove checks once a day and shows **Download** in Settings → Updates (plus a blue dot on the island).

---

## 3. Making the file people download

1. **Apple Developer Program** ($99/year, adult account holder). Without it, Macs block downloaded apps.
2. Xcode → **Product → Archive** → **Distribute App** → **Direct Distribution**. Xcode signs and notarizes Cove.
3. Put `Cove.app` in a `.dmg` (Disk Utility → File → New Image → Image from Folder, or the free app "DMG Canvas").
4. Upload the `.dmg` to Lemon Squeezy (buyers get it with their key) and to your website (free trial download).

---

## How the trial works
- It starts the first time Cove opens and lasts `trialDays` (7).
- It's saved in `~/Library/Application Support/Cove/`, so quitting or reinstalling doesn't reset it.
- After the trial, Cove still opens but the island shows the buy screen until a key is entered.
