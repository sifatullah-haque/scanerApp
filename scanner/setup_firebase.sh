#!/bin/bash

# Firebase Setup Script for raspberryPiProjct
# This script connects your Flutter app to Firebase

echo "🔥 Firebase Setup for raspberryPiProjct"
echo "========================================"
echo ""

# Check if Firebase CLI is installed
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI not found!"
    echo "Install it with: npm install -g firebase-tools"
    exit 1
fi

echo "✅ Firebase CLI found"
echo ""

# Login to Firebase (if not already logged in)
echo "📝 Checking Firebase login status..."
if ! firebase projects:list &> /dev/null; then
    echo "🔐 Please login to Firebase..."
    firebase login --no-localhost
else
    echo "✅ Already logged in to Firebase"
fi

echo ""
echo "🚀 Initializing Firebase in this project..."
echo ""

# Initialize Firebase
# We'll use a non-interactive approach by creating .firebaserc first
cat > .firebaserc << EOF
{
  "projects": {
    "default": "raspberryPiProjct"
  }
}
EOF

# Create firebase.json for Firestore
cat > firebase.json << 'EOF'
{
  "firestore": {
    "rules": "firestore.rules",
    "indexes": "firestore.indexes.json"
  }
}
EOF

# Create firestore.rules (open access for development)
cat > firestore.rules << 'EOF'
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
EOF

# Create firestore.indexes.json (empty for now)
cat > firestore.indexes.json << 'EOF'
{
  "indexes": [],
  "fieldOverrides": []
}
EOF

echo "✅ Firebase configuration files created"
echo ""
echo "📋 Configuration:"
echo "   Project: raspberryPiProjct"
echo "   Firestore: Enabled"
echo ""
echo "📝 Next steps:"
echo "   1. Download google-services.json from Firebase Console"
echo "   2. Place it in: android/app/google-services.json"
echo "   3. Run: flutter clean && flutter pub get"
echo ""
echo "✅ Firebase setup complete!"

