#!/bin/bash
# Start the Next.js dashboard

cd "$(dirname "$0")/dashboard"

echo "Starting dashboard on http://localhost:3876"
npm run dev
