# Responsive Test Report

Automated home/login regression passed at:

- 320 x 568
- 360 x 800
- 375 x 812
- 393 x 852
- 412 x 915
- 430 x 932
- 800 x 360
- 800 x 1280

The login required-field flow also passed at 1.8x text scale on a 320 x 568 test surface. The Xiaomi Mi A3 (720 x 1560 physical resolution) was inspected in portrait orientation: the home and login screens remained scrollable, the “Partner Account Login” heading and required-field errors were visible, and focusing the email field opened the software keyboard.

These are frontend/home-login checks. Full onboarding, camera/gallery/file picker, document upload, rotation, tablet behavior, and protected post-authentication screens remain unverified.
