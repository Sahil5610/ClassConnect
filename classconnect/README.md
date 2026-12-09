# classconnect

A new Flutter project.

## Local API configuration

Copy `.env.example` to `.env` and set the Firebase and Gemini API keys before
running the app. `.env` is ignored by Git.

The app loads `.env` as a Flutter asset, so these values are included in the
built client and can be extracted. Do not use this approach for production
server secrets; proxy Gemini requests through a backend and restrict API keys.
Android's `google-services.json` is also required by the Google Services Gradle
plugin and contains client configuration, not a server credential.
