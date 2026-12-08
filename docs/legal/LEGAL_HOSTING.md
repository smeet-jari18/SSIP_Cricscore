# Free Hosting Guide: CricScore Legal Documents on GitHub Pages

The Google Play Console requires public URLs for your **Privacy Policy** and **Account Deletion Instructions**.

You can host these documents for **free with zero hosting costs** using GitHub Pages.

---

## Step-by-Step Instructions

### Step 1: Create a Public GitHub Repository
1. Log in to [GitHub](https://github.com).
2. Click **New Repository**.
3. Name it `cricscore-legal` (or `cricscore-privacy`).
4. Set the repository visibility to **Public**.
5. Check **Add a README file** and click **Create repository**.

### Step 2: Add Your Legal Documents
1. In the repository, create an `index.html` or upload the Markdown files:
   - `privacy-policy.html` (or `privacy_policy.md`)
   - `terms-of-service.html` (or `terms_of_service.md`)
   - `account-deletion.html` (or `account_deletion.md`)
2. Before uploading, replace all placeholders:
   - `[LEGAL_ENTITY_NAME_PLACEHOLDER]` $\rightarrow$ Your business name or developer name (e.g. *CricScore Team*).
   - `[CONTACT_EMAIL_PLACEHOLDER]` $\rightarrow$ Your real support email (e.g. *support@cricscore.app* or *yourname@gmail.com*).
   - `[LEGAL_JURISDICTION_PLACEHOLDER]` $\rightarrow$ Your state/country (e.g. *India*).

### Step 3: Enable GitHub Pages
1. In your repository, click **Settings** (gear icon on the top tab).
2. On the left sidebar under *Code and automation*, click **Pages**.
3. Under **Build and deployment** $\rightarrow$ **Source**, select **Deploy from a branch**.
4. Under **Branch**, choose `main` (or `master`) and directory `/ (root)`. Click **Save**.
5. Wait 1–2 minutes. GitHub will generate a green banner:
   > Your site is live at `https://<your-username>.github.io/cricscore-legal/`

### Step 4: Add URLs to Google Play Console
Once your GitHub Pages site is live, enter the following URLs into Google Play Console:
1. **Privacy Policy URL:**
   `https://<your-username>.github.io/cricscore-legal/privacy_policy.html`  
   *(Place under Play Console $\rightarrow$ App content $\rightarrow$ Privacy policy)*
2. **Account Deletion URL:**
   `https://<your-username>.github.io/cricscore-legal/account_deletion.html`  
   *(Place under Play Console $\rightarrow$ App content $\rightarrow$ Data safety $\rightarrow$ Delete account URL)*

---

## Alternative: GitHub Gist or Cloudflare Pages
- **GitHub Gist:** If you prefer a single-click approach, create a public Gist at [gist.github.com](https://gist.github.com) with `PrivacyPolicy.md` and copy the public Gist URL.
- **Cloudflare Pages:** Connect the repository to Cloudflare Pages for custom domains with free automatic SSL.

