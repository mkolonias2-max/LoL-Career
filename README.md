# LoL Career

Offline Android player-career simulator. Reuses League Manager's 60-club mixed-2026 scenario, vintage 116-champion pool, seeded role-aware match model and procedural combat avatar assets. Inspired by Snooker Career's player-centred progression and save system.

Choose Origins or immediate pro offers, create your own handle and role, train, play solo queue, accept contracts, earn selection against your positional rival, and play a compressed regional season and international knockout. Career and seasonal statistics, money, reputation, fatigue, champion mastery and contracts persist in five separate save slots. The competition format and player ratings are fictional.

Unofficial fan simulator. Original procedural 3D geometry, not Riot's models or client assets. This first version is a simulation/replay, not a fully controllable MOBA. No claim of current official rosters or tournament rules.

## Development and decisions (v0.2)
All 14 player attributes train in parallel with saved fractional XP and can reach 100. Career events appear every two played weeks and affect training, fatigue, morale, trust and team cohesion. Existing saves gain optional legacy development recovery. In watched matches, decisions at minutes 8, 18 and 24 alter the following six simulated minutes without changing the displayed past; instant results use the default tactics for unanswered choices. Old pending matches keep their existing outcome.

## Personal champion pool (v0.3)
Start with two champions at mastery 100 and 50. Pool capacity is floor(Champion Pool / 10), bounded to 2–10. Each completed week automatically simulates 20 solo queue games on one champion, gaining five mastery per game until 100. After mastering all current picks, the next week adds a role-appropriate champion if capacity permits. Professional games and career events cannot add extra mastery; events formerly giving mastery instead give ranked points. The personal pool lists only retained champions; drafts prefer personal picks and emergency unfamiliar picks have an attribute penalty. Existing saves retain preferred and highest-mastery eligible picks up to capacity.
