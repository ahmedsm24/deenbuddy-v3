# Export instructions — Deen Buddy V3 CP1 handoff

Large binaries live here and in the Project Agent Store `handoff/` folder; they are **not** committed to git.

## Files in `exports/`

| File | Purpose |
|---|---|
| `DeenBuddy_V3_Full_Source_Handoff.zip` | Full CP1 source + docs + screenshots + takeover doc |
| `DeenBuddy_V3_Full_Source_Handoff.sha256` | Checksums and zip inventory |
| `deen-buddy-cp1.bundle` | Optional `git bundle` (`main` + CP1 branch) |
| `EXPORT_INSTRUCTIONS.md` | This file |

## Restore from zip

```sh
mkdir -p ~/deen-buddy && cd ~/deen-buddy
unzip /path/to/DeenBuddy_V3_Full_Source_Handoff.zip
shasum -a 256 -c /path/to/DeenBuddy_V3_Full_Source_Handoff.sha256
brew install xcodegen
xcodegen generate
open DeenBuddy.xcodeproj
```

## Restore from git bundle (optional)

```sh
git clone /path/to/deen-buddy-cp1.bundle deen-buddy
cd deen-buddy
git checkout cursor/checkpoint-1-native-foundation-7d18
# Copy or compare GPT6_ASTRA_TAKEOVER.md from zip if needed; bundle matches commit 5ab623d
```

## Re-create export (maintainers)

From a clean checkout at `5ab623d`:

```sh
zip -r exports/DeenBuddy_V3_Full_Source_Handoff.zip \
  .gitignore README.md project.yml GPT6_ASTRA_TAKEOVER.md \
  Packages DeenBuddy DeenBuddyUITests Design docs \
  -x "*/.DS_Store" "*.DS_Store" "build/*" "*/build/*" "*.xcresult/*" \
     "*/DerivedData/*" "*/.build/*" ".git/*" "DeenBuddy.xcodeproj/*" "exports/*"
git bundle create exports/deen-buddy-cp1.bundle cursor/checkpoint-1-native-foundation-7d18 main
shasum -a 256 exports/DeenBuddy_V3_Full_Source_Handoff.zip
```
