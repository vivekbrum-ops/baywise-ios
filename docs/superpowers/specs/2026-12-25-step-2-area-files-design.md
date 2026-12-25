# Step 2: area files

**Why:** car parks near a point, still there with no signal.

**Approaches:** (A) download only the 3x3 squares around the viewed point; (B) download the whole UK
(offline everywhere, but about 720 requests an install against a small free transfer limit). **Picked: A.**

**Rules:** index checked after 6 hours; files kept in Application Support, not backed up, replaced only
once the new one is saved; no URL cache (404s are served as cacheable for a year); a listed file that is
missing refetches the index once; a newer `format` or a broken file never overwrites good data.

**Later:** `price` decoding (step 5, raw files are already saved), street files (step 6), screens (step 3).
