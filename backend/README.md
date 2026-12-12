# ZealChat Backend

Express server migrated from Firebase Cloud Functions. Can be deployed on Railway, Render, or self-hosted VPS.

## 🚀 Quick Start - Railway Deployment

### Step 1: Push Code to GitHub

```bash
cd backend
git init
git add .
git commit -m "Initial backend setup"

# Create GitHub repo and push
git remote add origin https://github.com/YOUR_USERNAME/zealchat-backend.git
git branch -M main
git push -u origin main
```

### Step 2: Deploy on Railway

1. Go to [railway.app](https://railway.app)
2. Click **"New Project"**
3. Select **"Deploy from GitHub repo"**
4. Choose your `zealchat-backend` repository
5. Railway will automatically detect Node.js and start building

### Step 3: Add Environment Variables

In Railway dashboard:

1. Click your project → **"Variables"** tab
2. Add these variables (**CRITICAL - Get from Firebase Console**)