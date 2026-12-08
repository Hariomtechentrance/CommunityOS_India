// Seeds realistic demo content around Bommanahalli, Bengaluru (where the
// tutorial persona "Rahul Verma" lives) into the LOCAL dev database, so the
// tutorial videos show a living neighbourhood instead of empty screens.
//
// Every row this creates has an id starting with "tut_", so it is safe to
// re-run (it wipes and recreates its own rows) and easy to remove:
//   node tutorials/seed/seed.js           # (re)seed
//   node tutorials/seed/seed.js --remove  # delete everything it created
//
// Media is served by tutorials/serve_media.py on http://localhost:8099
// (reachable from the emulator through `adb reverse tcp:8099 tcp:8099`).

const path = require('path');
const BACKEND = path.resolve(__dirname, '../../backend');
require(path.join(BACKEND, 'node_modules/dotenv')).config({ path: path.join(BACKEND, '.env') });
const { PrismaClient } = require(path.join(BACKEND, 'node_modules/@prisma/client'));
const prisma = new PrismaClient();

const MEDIA = 'http://localhost:8099';
const img = (k) => `${MEDIA}/img/${k}.jpg`;
const reel = (k) => `${MEDIA}/reels/${k}.mp4`;

const AREA = 'Bommanahalli Bengaluru';
const PIN = '560068';
const CITY = 'Bengaluru';
const STATE = 'Karnataka';
const BASE = { lat: 12.9050, lng: 77.6276 };
const RAHUL = 'cmx1vfwc1000z6wkuhsrt7bz0';
const SOCIETY = 'cmx1pfepf0000iv7dhsavnwd4'; // "Demo Society (Preview)"

const now = Date.now();
const ago = (mins) => new Date(now - mins * 60 * 1000);
const ahead = (mins) => new Date(now + mins * 60 * 1000);
const H = 60;
const D = 24 * H;

// New neighbours (demo phones so /auth/demo-login works for them too).
const PEOPLE = [
  { id: 'tut_priya', name: 'Priya Nair', username: 'priya.nair', interests: ['cooking', 'yoga', 'reading', 'food'], d: [0.0021, -0.0012] },
  { id: 'tut_vikram', name: 'Vikram Shetty', username: 'vikram.shetty', interests: ['cricket', 'running', 'tech'], d: [-0.0015, 0.0018] },
  { id: 'tut_meera', name: 'Meera Joshi', username: 'meera.joshi', interests: ['gardening', 'reading', 'music'], d: [0.0008, 0.0025] },
  { id: 'tut_sanjay', name: 'Sanjay Reddy', username: 'sanjay.reddy', interests: ['badminton', 'tech', 'startups', 'cricket'], d: [-0.0022, -0.0009] },
  { id: 'tut_kavya', name: 'Kavya Menon', username: 'kavya.clicks', interests: ['photography', 'travel', 'food'], d: [0.0012, -0.0024] },
  { id: 'tut_imran', name: 'Imran Khan', username: 'imran.k', interests: ['football', 'fitness', 'running'], d: [-0.0006, 0.0011] },
];

// Existing seeded neighbours/shops (ids "ss_*") - given demo phones and interests.
const EXISTING = {
  ss_ananya: ['yoga', 'running', 'gardening'],
  ss_ravi: ['cricket', 'music'],
  ss_lakshmi: ['cooking', 'food'],
  ss_arjun: ['cricket', 'tech', 'running'],
  ss_fatima: ['reading', 'cooking'],
};

// Base accounts the tutorial content builds on. They used to exist in the
// local dev database already; on 2026-12-08 that database was accidentally
// wiped, so they are recreated here when missing (with demo phones, so
// /auth/demo-login works for every one of them). Ids are kept so links,
// scripts and the tutorial driver keep working. Not removed by --remove.
const BASE_USERS = [
  { id: RAHUL, name: 'Rahul Verma', username: 'rahul.verma', d: [0, 0] },
  { id: 'ss_ananya', name: 'Ananya Rao', username: 'ananya.rao', d: [0.0014, 0.0007] },
  { id: 'ss_ravi', name: 'Ravi Kumar', username: 'ravi.kumar', d: [-0.0011, -0.0016] },
  { id: 'ss_lakshmi', name: 'Lakshmi Iyer', username: 'lakshmi.iyer', d: [0.0019, 0.0016] },
  { id: 'ss_arjun', name: 'Arjun Gowda', username: 'arjun.gowda', d: [-0.0019, 0.0004] },
  { id: 'ss_fatima', name: 'Fatima Sheikh', username: 'fatima.sheikh', d: [0.0004, -0.0019] },
  { id: 'ss_cafe', name: 'Brew Corner Café', username: 'brewcorner', d: [0.0010, 0.0010] },
  { id: 'ss_srisai', name: 'Sri Sai Provisions', username: 'srisai.provisions', d: [-0.0008, 0.0021] },
  { id: 'ss_pharma', name: 'Wellness Pharmacy', username: 'wellness.pharmacy', d: [0.0023, -0.0003] },
];

async function ensureBase() {
  for (const u of BASE_USERS) {
    await prisma.user.upsert({
      where: { id: u.id },
      update: {},
      create: {
        id: u.id, name: u.name, username: u.username, phone: `+91-demo-${u.id}`,
        area: AREA, pincode: PIN, city: CITY, state: STATE, addressLine: 'Bommanahalli',
        latitude: BASE.lat + u.d[0], longitude: BASE.lng + u.d[1], createdAt: ago(90 * D),
      },
    });
  }
  // Same name the backend's demo login looks for, so it reuses this society.
  await prisma.society.upsert({
    where: { id: SOCIETY },
    update: {},
    create: {
      id: SOCIETY, name: 'Demo Society (Preview)', addressLine: 'Whitefield Main Road',
      city: CITY, state: STATE, pincode: '560066',
    },
  });
  const admin = await prisma.membership.findFirst({ where: { userId: RAHUL, societyId: SOCIETY } });
  if (!admin) {
    await prisma.membership.create({
      data: { userId: RAHUL, societyId: SOCIETY, role: 'COMMITTEE_ADMIN', status: 'APPROVED' },
    });
  }
}

async function removeAll() {
  // Order matters only where there is no cascade from a tut_ parent.
  const like = { startsWith: 'tut_' };
  await prisma.campaign.deleteMany({ where: { id: like } });
  await prisma.message.deleteMany({ where: { id: like } });
  await prisma.follow.deleteMany({ where: { id: like } });
  await prisma.reelComment.deleteMany({ where: { id: like } });
  await prisma.reelLike.deleteMany({ where: { id: like } });
  await prisma.reel.deleteMany({ where: { id: like } });
  await prisma.storyView.deleteMany({ where: { id: like } });
  await prisma.story.deleteMany({ where: { id: like } });
  await prisma.areaPostComment.deleteMany({ where: { id: like } });
  await prisma.areaPostReaction.deleteMany({ where: { id: like } });
  await prisma.areaPostInterest.deleteMany({ where: { id: like } });
  await prisma.areaPost.deleteMany({ where: { id: like } });
  await prisma.jobApplication.deleteMany({ where: { id: like } });
  await prisma.jobPosting.deleteMany({ where: { id: like } });
  await prisma.goalCheckIn.deleteMany({ where: { id: like } });
  await prisma.goalCommunityMember.deleteMany({ where: { id: like } });
  await prisma.goalCommunity.deleteMany({ where: { id: like } });
  await prisma.businessBroadcast.deleteMany({ where: { id: like } });
  await prisma.businessCatalogItem.deleteMany({ where: { id: like } });
  await prisma.businessProfile.deleteMany({ where: { id: like } });
  await prisma.projectUpdate.deleteMany({ where: { id: like } });
  await prisma.project.deleteMany({ where: { id: like } });
  await prisma.comment.deleteMany({ where: { id: like } });
  await prisma.pollVote.deleteMany({ where: { id: like } });
  await prisma.pollOption.deleteMany({ where: { id: like } });
  await prisma.poll.deleteMany({ where: { id: like } });
  await prisma.eventRsvp.deleteMany({ where: { id: like } });
  await prisma.event.deleteMany({ where: { id: like } });
  await prisma.listing.deleteMany({ where: { id: like } });
  await prisma.notice.deleteMany({ where: { id: like } });
  await prisma.complaint.deleteMany({ where: { id: like } });
  await prisma.post.deleteMany({ where: { id: like } });
  await prisma.membership.deleteMany({ where: { id: like } });
  await prisma.unit.deleteMany({ where: { id: like } });
  await prisma.coinTransaction.deleteMany({ where: { id: like } });
  await prisma.wallet.deleteMany({ where: { id: like } });
  await prisma.user.deleteMany({ where: { id: like } });
}

let seq = 0;
const tid = (p) => `tut_${p}_${(++seq).toString().padStart(4, '0')}`;

async function main() {
  await removeAll();
  if (process.argv.includes('--remove')) {
    console.log('Removed all tut_* rows.');
    return;
  }
  await ensureBase();

  // --- people ------------------------------------------------------------------
  for (const p of PEOPLE) {
    await prisma.user.create({
      data: {
        id: p.id, name: p.name, username: p.username, phone: `+91-demo-${p.id}`,
        area: AREA, pincode: PIN, city: CITY, state: STATE, addressLine: 'Bommanahalli',
        latitude: BASE.lat + p.d[0], longitude: BASE.lng + p.d[1],
        interests: p.interests, connectEnabled: true, createdAt: ago(30 * D),
      },
    });
  }
  for (const [id, interests] of Object.entries(EXISTING)) {
    await prisma.user.update({
      where: { id },
      data: { phone: `+91-demo-${id}`, interests, connectEnabled: true, state: STATE, city: CITY },
    });
  }
  // A just-signed-up account (no name, no location yet) for the
  // "Getting started" chapter's profile setup.
  await prisma.user.create({ data: { id: 'tut_newbie', phone: '+91-demo-tut_newbie', username: 'neha.new' } });
  // A neighbour with no society yet, for the "Join or create a society" chapter.
  await prisma.user.create({
    data: {
      id: 'tut_neha', name: 'Neha Gupta', username: 'neha.gupta', phone: '+91-demo-tut_neha',
      area: AREA, pincode: PIN, city: CITY, state: STATE, addressLine: 'Bommanahalli',
      latitude: BASE.lat + 0.001, longitude: BASE.lng - 0.001, createdAt: ago(3 * D),
    },
  });
  // The persona: a filled-in professional profile; Connect left OFF so the
  // Connect video can show switching it on.
  await prisma.user.update({
    where: { id: RAHUL },
    data: {
      area: AREA, pincode: PIN, city: CITY, state: STATE, addressLine: '4th Cross, Bommanahalli',
      latitude: BASE.lat, longitude: BASE.lng,
      headline: 'Product designer · weekend cricketer',
      skills: ['UI design', 'Figma', 'Photography'],
      availableFor: ['Freelance projects'],
      interests: [], connectEnabled: false,
    },
  });

  const near = (dLat, dLng) => ({ latitude: BASE.lat + dLat, longitude: BASE.lng + dLng });

  // --- area posts ----------------------------------------------------------------
  const posts = [
    { id: 'tut_post_diwali', userId: 'tut_priya', kind: 'SOCIAL_EVENT', title: 'Diwali get-together at the park this Saturday 🪔',
      description: 'Bring a diya and a sweet to share! Rangoli for kids at 5:30, lighting at 6:30. Everyone in the neighbourhood is welcome.',
      imageUrls: [img('diwali')], location: 'Bommanahalli Park, 4th Cross', activityTime: 'Sat, 6:00 PM', at: 50, ...near(0.0018, -0.0010) },
    { id: 'tut_post_cricket', userId: 'tut_vikram', kind: 'SPORTS_INVITE', title: 'Sunday cricket – need 3 more players',
      description: 'Tennis-ball cricket at the school ground. All levels welcome, we just want a good game!',
      sportName: 'Cricket', activityTime: 'Sun, 7:00 AM', partnersNeeded: 3, at: 2 * H, ...near(-0.0016, 0.0016) },
    { id: 'tut_post_dog', userId: 'tut_meera', kind: 'HELP_REQUEST', title: 'Lost: black labrador "Bruno" near Hosur Road',
      description: 'He slipped his leash this morning near the bus stop. Very friendly, wearing a red collar. Please call or message me if you see him 🙏',
      imageUrls: [img('labrador')], location: 'Hosur Road bus stop', at: 3 * H, ...near(0.0009, 0.0022) },
    { id: 'tut_post_combo', userId: 'ss_cafe', kind: 'SHOP', title: 'Filter coffee + 2 samosas for just ₹60 ☕',
      description: 'Our weekday combo is back! Fresh samosas every hour from 4pm. Dine in or takeaway.',
      imageUrls: [img('coffee'), img('samosa')], offerText: 'Combo ₹60', businessHours: '7 AM – 10 PM', businessCategory: 'Café', at: 4 * H, ...near(0.0002, -0.0011) },
    { id: 'tut_post_lights', userId: 'ss_ravi', kind: 'SAFETY_ALERT', title: 'Streetlights off on 3rd Main – walk carefully',
      description: 'Half the streetlights on 3rd Main have been off since yesterday. I have complained to BESCOM. Please use a torch at night.',
      imageUrls: [img('streetlight')], at: 5 * H, ...near(-0.0008, 0.0015) },
    { id: 'tut_post_badminton', userId: 'tut_sanjay', kind: 'SPORTS_INVITE', title: 'Badminton partner wanted for evening games',
      description: 'I play doubles at the indoor court near the lake, 7–8 pm on weekdays. Looking for one more regular partner.',
      imageUrls: [img('badminton')], sportName: 'Badminton', activityTime: 'Weekdays, 7:00 PM', partnersNeeded: 1, at: 6 * H, ...near(-0.0021, -0.0008) },
    { id: 'tut_post_pothole', userId: 'tut_kavya', kind: 'UPDATE', title: 'Pothole on the service road – repair work started',
      description: 'BBMP crew started fixing the big pothole on the Hosur Road service lane today. Expect slow traffic till evening.',
      imageUrls: [img('pothole')], at: 8 * H, ...near(0.0013, -0.0023) },
    { id: 'tut_post_veg', userId: 'ss_srisai', kind: 'SHOP', title: 'Farm-fresh vegetables arrived this morning 🥕',
      description: 'Carrots, beetroot, radish and leafy greens straight from Hosakote farms. Free home delivery above ₹300.',
      imageUrls: [img('vegetables')], offerText: 'Free delivery above ₹300', businessHours: '6 AM – 9 PM', businessCategory: 'Grocery', at: 10 * H, ...near(-0.0001, -0.0006) },
    { id: 'tut_post_football', userId: 'tut_imran', kind: 'SOCIAL_EVENT', title: 'Free kids football trial this Sunday ⚽',
      description: 'Coaching for ages 6–14 at the community ground. Free trial session, just bring water and sports shoes.',
      imageUrls: [img('football')], location: 'Community ground, 7th Cross', activityTime: 'Sun, 4:00 PM', at: 12 * H, ...near(-0.0005, 0.0012) },
    { id: 'tut_post_tailor', userId: 'ss_fatima', kind: 'SERVICE_REQUEST', title: 'Can anyone recommend a good tailor?',
      description: 'Need two blouses stitched before the wedding next week. Someone reliable nearby, please!',
      imageUrls: [img('tailor')], serviceType: 'Tailoring', at: 20 * H, ...near(0.0008, 0.0005) },
    { id: 'tut_post_dosa', userId: 'ss_lakshmi', kind: 'SHOP', title: 'Weekend special: dosa batter + coconut chutney',
      description: 'Stone-ground batter with fresh chutney, ₹90 for the pair. Order by Friday night for Saturday morning delivery.',
      imageUrls: [img('dosa')], offerText: '₹90 combo', businessHours: '6 AM – 11 AM', businessCategory: 'Home kitchen', at: 1 * D, ...near(0.0021, -0.0027) },
    { id: 'tut_post_trees', userId: 'ss_ananya', kind: 'SOCIAL_EVENT', title: 'Tree plantation drive – volunteers needed 🌱',
      description: 'Planting 50 saplings along the lake path. Gloves and tools provided. Come for an hour, or stay for the morning!',
      imageUrls: [img('cleanup')], location: 'Lake path, Bommanahalli', activityTime: 'Next Sun, 8:00 AM', at: 1 * D + 2 * H, ...near(0.0011, 0.0012) },
    { id: 'tut_post_bp', userId: 'ss_pharma', kind: 'SHOP', title: 'Free BP and sugar check every Saturday',
      description: 'Walk in between 10 AM and 1 PM. No appointment needed. Senior citizens get 10% off medicines.',
      imageUrls: [img('pharmacy')], offerText: '10% off for seniors', businessHours: '8 AM – 11 PM', businessCategory: 'Pharmacy', at: 1 * D + 5 * H, ...near(-0.0004, 0.0012) },
    { id: 'tut_post_water', userId: 'tut_meera', kind: 'UPDATE', title: 'Hand pump at 2nd Cross is working again',
      description: 'Thanks to everyone who chipped in for the repair! Water is clean and flowing.',
      imageUrls: [img('water')], at: 2 * D, ...near(0.0006, 0.0021) },
  ];
  for (const p of posts) {
    const { at, ...data } = p;
    await prisma.areaPost.create({
      data: { ...data, area: AREA, pincode: PIN, visibility: 'NEARBY', radiusKm: 5, imageUrls: data.imageUrls || [], createdAt: ago(at) },
    });
  }

  const everyone = ['tut_priya', 'tut_vikram', 'tut_meera', 'tut_sanjay', 'tut_kavya', 'tut_imran', 'ss_ananya', 'ss_ravi', 'ss_lakshmi', 'ss_arjun', 'ss_fatima'];
  const engagement = {
    tut_post_diwali: { interested: 8, reactions: ['❤️', '🎉', '❤️', '👍', '🪔', '🎉'], comments: [['tut_kavya', "Count me in! I'll bring kaju katli 😄"], ['ss_ananya', 'Lovely idea. Can we do a rangoli competition too?'], ['tut_priya', '@Ananya yes! Prizes for the kids 🎨']] },
    tut_post_cricket: { interested: 4, reactions: ['👍', '🏏', '🔥'], comments: [['ss_arjun', "I'm in. Will bring the stumps."], ['tut_sanjay', 'Me too, 7 sharp?']] },
    tut_post_dog: { interested: 2, reactions: ['🙏', '😢', '🙏', '❤️'], comments: [['ss_ravi', "Sharing in my building's group. Hope he's back soon!"], ['tut_imran', 'Saw a black lab near the petrol bunk 20 mins ago!']] },
    tut_post_combo: { interested: 6, reactions: ['😋', '❤️', '☕', '😋'], comments: [['tut_vikram', 'Best filter coffee in the area, no contest.']] },
    tut_post_lights: { interested: 1, reactions: ['👍', '🙏'], comments: [['tut_meera', 'Thanks for raising it Ravi!']] },
    tut_post_badminton: { interested: 2, reactions: ['🏸'], comments: [] },
    tut_post_football: { interested: 5, reactions: ['⚽', '👍', '❤️'], comments: [['ss_fatima', 'My son would love this. Is it really free?'], ['tut_imran', 'Yes, the first session is free!']] },
    tut_post_trees: { interested: 9, reactions: ['🌱', '❤️', '👏', '🌱', '👍'], comments: [['tut_priya', 'Will be there with my kids!']] },
    tut_post_dosa: { interested: 3, reactions: ['😋', '😋'], comments: [] },
  };
  for (const [postId, e] of Object.entries(engagement)) {
    const people = everyone.filter((u) => posts.find((p) => p.id === postId).userId !== u);
    for (let i = 0; i < e.interested && i < people.length; i++) {
      await prisma.areaPostInterest.create({ data: { id: tid('int'), areaPostId: postId, userId: people[i] } });
    }
    for (let i = 0; i < e.reactions.length && i < people.length; i++) {
      await prisma.areaPostReaction.create({ data: { id: tid('react'), areaPostId: postId, userId: people[people.length - 1 - i], emoji: e.reactions[i] } });
    }
    let t = posts.find((p) => p.id === postId).at;
    for (const [authorId, body] of e.comments) {
      t = Math.max(1, t - 15);
      await prisma.areaPostComment.create({ data: { id: tid('cmt'), areaPostId: postId, authorId, body, createdAt: ago(t) } });
    }
  }

  // --- stories -------------------------------------------------------------------
  const stories = [
    ['tut_priya', 'sunrise', 5 * H], ['tut_kavya', 'streetfood', 4 * H], ['tut_meera', 'plants', 3 * H],
    ['ss_cafe', 'cake', 2 * H], ['tut_vikram', 'park', 70], ['ss_ananya', 'rain', 30],
  ];
  for (const [userId, k, at] of stories) {
    await prisma.story.create({
      data: { id: tid('story'), userId, mediaUrl: img(k), mediaType: 'IMAGE', area: AREA, createdAt: ago(at), expiresAt: ahead(7 * D) },
    });
  }

  // --- reels -------------------------------------------------------------------------
  const reels = [
    ['tut_kavya', 'chaat', 'Best chaat in Bommanahalli? This corner stall wins every time 😋 #streetfood', 3 * H],
    ['tut_priya', 'diya', 'Our lane is ready for Diwali ✨🪔 Can’t wait for Saturday!', 6 * H],
    ['ss_cafe', 'coffee', 'How we brew the perfect filter coffee ☕ Come try it!', 9 * H],
    ['tut_meera', 'garden', 'My little terrace garden is finally blooming 🌿', 20 * H],
    ['tut_imran', 'football', 'Sunday football with the kids ⚽ Free trial this week!', 1 * D + 3 * H],
  ];
  const linked = { coffee: 'tut_post_combo' };
  for (const [userId, k, caption, at] of reels) {
    const id = `tut_reel_${k}`;
    await prisma.reel.create({ data: { id, userId, videoUrl: reel(k), caption, createdAt: ago(at), linkedAreaPostId: linked[k] || null } });
    const likers = everyone.filter((u) => u !== userId).slice(0, 4 + (k.length % 5));
    for (const u of likers) await prisma.reelLike.create({ data: { id: tid('rlike'), reelId: id, userId: u } });
  }
  const reelComments = [
    ['tut_reel_chaat', 'tut_vikram', 'Going there tonight!'], ['tut_reel_chaat', 'ss_lakshmi', 'The pani puri there is amazing 👌'],
    ['tut_reel_diya', 'tut_meera', 'So pretty! ✨'], ['tut_reel_coffee', 'tut_sanjay', 'My daily fuel ☕'],
  ];
  for (const [reelId, authorId, body] of reelComments) {
    await prisma.reelComment.create({ data: { id: tid('rcmt'), reelId, authorId, body } });
  }

  // --- follows ---------------------------------------------------------------------
  const follows = [
    [RAHUL, 'tut_priya'], [RAHUL, 'tut_vikram'], [RAHUL, 'ss_ananya'], [RAHUL, 'ss_cafe'],
    ['tut_priya', RAHUL], ['tut_vikram', RAHUL], ['tut_meera', RAHUL], ['tut_kavya', RAHUL], ['tut_sanjay', RAHUL],
    ['tut_kavya', 'tut_priya'], ['tut_meera', 'tut_priya'], ['ss_ananya', 'tut_priya'], ['tut_imran', 'tut_priya'],
  ];
  for (const [followerId, followingId] of follows) {
    await prisma.follow.create({ data: { id: tid('follow'), followerId, followingId } });
  }

  // --- messages ----------------------------------------------------------------------
  const threads = {
    tut_priya: [
      ['them', 'Hi Rahul! Are you coming for the Diwali get-together on Saturday?', 95],
      ['me', 'Hey Priya! Yes, definitely 😊 Should I bring anything?', 90],
      ['them', 'Some diyas would be great, we are a bit short.', 88],
      ['me', 'Done. I will pick up a dozen from the market tomorrow.', 85],
      ['them', 'Thank you! See you there 🪔', 84],
    ],
    ss_cafe: [
      ['me', 'Hi, can I order 10 filter coffees for a meeting at 4pm?', 300],
      ['them', 'Sure Rahul! Delivery or pickup?', 296],
      ['me', 'Pickup please.', 295],
      ['them', 'Noted. It will be ready at 3:50 ☕', 290],
    ],
    tut_vikram: [
      ['them', 'Bro, cricket on Sunday? We need you as wicket-keeper 😄', 600],
      ['me', 'Haha sure, count me in!', 590],
    ],
    ss_ananya: [
      ['them', 'Thanks for joining yoga last week! Same time this Sunday?', 1500],
      ['me', 'Yes! It was really refreshing 🙏', 1490],
    ],
  };
  for (const [other, msgs] of Object.entries(threads)) {
    for (const [who, body, at] of msgs) {
      await prisma.message.create({
        data: { id: tid('msg'), senderId: who === 'me' ? RAHUL : other, receiverId: who === 'me' ? other : RAHUL, body, createdAt: ago(at) },
      });
    }
  }

  // --- society (Demo Society (Preview)) ---------------------------------------------
  const units = [['tut_unit_a101', 'A-101', 'Tower A'], ['tut_unit_a204', 'A-204', 'Tower A'], ['tut_unit_b302', 'B-302', 'Tower B'], ['tut_unit_b105', 'B-105', 'Tower B'], ['tut_unit_c401', 'C-401', 'Tower C']];
  for (const [id, unitNumber, blockName] of units) {
    await prisma.unit.create({ data: { id, societyId: SOCIETY, unitNumber, blockName } });
  }
  const members = [
    ['tut_priya', 'tut_unit_a101', 'RESIDENT', 'APPROVED'], ['tut_meera', 'tut_unit_a204', 'RESIDENT', 'APPROVED'],
    ['tut_kavya', 'tut_unit_b302', 'RESIDENT', 'APPROVED'], ['tut_vikram', 'tut_unit_b105', 'SECURITY', 'APPROVED'],
    ['tut_sanjay', 'tut_unit_c401', 'RESIDENT', 'PENDING'], ['tut_imran', null, 'RESIDENT', 'PENDING'],
  ];
  for (const [userId, unitId, role, status] of members) {
    await prisma.membership.create({ data: { id: tid('mem'), userId, societyId: SOCIETY, unitId, role, status } });
  }
  await prisma.notice.create({ data: { id: tid('notice'), societyId: SOCIETY, authorId: RAHUL, title: 'Lift maintenance in Tower B – Tuesday 10 AM to 1 PM', body: 'The Tower B lift will be serviced on Tuesday. Please use the Tower A lift or stairs during this time. Sorry for the inconvenience.', createdAt: ago(5 * H) } });
  await prisma.notice.create({ data: { id: tid('notice'), societyId: SOCIETY, authorId: RAHUL, title: 'Monthly maintenance due by the 10th', body: 'Please pay this month’s maintenance by the 10th to avoid a late fee. UPI details are on the notice board near the gate.', createdAt: ago(2 * D) } });

  const poll = await prisma.poll.create({ data: { id: 'tut_poll_gym', societyId: SOCIETY, authorId: RAHUL, question: 'Should we convert the unused hall into a small gym?', createdAt: ago(1 * D) } });
  const options = [];
  for (const label of ['Yes, great idea', 'Only if the cost is low', 'No, keep it as a hall']) {
    options.push(await prisma.pollOption.create({ data: { id: tid('opt'), pollId: poll.id, label } }));
  }
  const votes = [['tut_priya', 0], ['tut_meera', 0], ['tut_kavya', 1], ['tut_vikram', 0]];
  for (const [userId, o] of votes) {
    await prisma.pollVote.create({ data: { id: tid('vote'), pollId: poll.id, pollOptionId: options[o].id, userId } });
  }

  const ev = await prisma.event.create({ data: { id: 'tut_event_holi', societyId: SOCIETY, authorId: 'tut_priya', title: 'Society Diwali dinner', description: 'Potluck dinner on the terrace with music and a small cultural programme for the kids. Bring one dish to share!', location: 'Tower A terrace', startAt: ahead(4 * D + 3 * H), createdAt: ago(1 * D) } });
  for (const [userId, status] of [['tut_meera', 'GOING'], ['tut_kavya', 'GOING'], ['tut_vikram', 'MAYBE']]) {
    await prisma.eventRsvp.create({ data: { id: tid('rsvp'), eventId: ev.id, userId, status } });
  }

  const sp = await prisma.post.create({ data: { id: 'tut_spost_cat', societyId: SOCIETY, authorId: 'tut_meera', type: 'QUESTION', title: 'Has anyone seen a grey cat near Tower C?', body: 'Our cat Mishti has been missing since last night. She is grey with white paws. Please let me know if you spot her!', createdAt: ago(3 * H) } });
  for (const [authorId, body] of [['tut_kavya', 'I think I saw her near the parking area this morning!'], ['tut_priya', 'Will keep an eye out 🙏']]) {
    await prisma.comment.create({ data: { id: tid('scmt'), postId: sp.id, authorId, body } });
  }
  await prisma.post.create({ data: { id: 'tut_spost_plumber', societyId: SOCIETY, authorId: 'tut_kavya', type: 'RECOMMENDATION', title: 'Great plumber – Suresh', body: 'Suresh fixed our kitchen leak in 30 minutes and charged a fair price. Highly recommend! Ask me for his number.', createdAt: ago(8 * H) } });

  const listings = [
    ['tut_priya', 'ITEM_SALE', 'Kids bicycle, 16 inch', 'Used for one year, in great condition. Training wheels included.', 2200, 'bicycle'],
    ['tut_meera', 'ITEM_FREE', 'Free: books for school kids', 'A box of story books and NCERT textbooks (classes 5–7). Free to anyone who needs them.', null, 'books'],
    ['tut_kavya', 'ITEM_SALE', 'Single-door fridge, 190L', 'Moving out, selling my fridge. Works perfectly. Pick up from B-302.', 6500, 'fridge'],
    ['tut_vikram', 'ITEM_RENT', 'Armchair available on rent', 'Comfortable armchair, ₹300 per month. Good for a reading corner.', 300, 'sofa'],
  ];
  for (const [sellerId, category, title, description, price, k] of listings) {
    await prisma.listing.create({ data: { id: tid('listing'), societyId: SOCIETY, sellerId, category, title, description, price, imageUrls: [img(k)], createdAt: ago(seq * 37) } });
  }
  await prisma.complaint.create({ data: { id: tid('complaint'), societyId: SOCIETY, raisedById: 'tut_meera', unitId: 'tut_unit_a204', category: 'Electrical', description: 'Corridor light outside A-204 has been flickering for three days.', status: 'IN_PROGRESS', createdAt: ago(2 * D) } });
  await prisma.complaint.create({ data: { id: tid('complaint'), societyId: SOCIETY, raisedById: 'tut_kavya', unitId: 'tut_unit_b302', category: 'Cleanliness', description: 'Garbage not collected from Tower B on Monday.', status: 'RESOLVED', createdAt: ago(4 * D) } });

  // --- jobs ------------------------------------------------------------------------------
  const jobs = [
    ['ss_cafe', 'Barista (part-time)', 'Brew Corner Café', 'PART_TIME', 12000, 15000, 'month', 'Make coffee, serve customers and keep the counter clean. Evening shift, 5–10 PM. Training provided.'],
    ['ss_srisai', 'Delivery helper', 'Sri Sai Provisions', 'FULL_TIME', 14000, 16000, 'month', 'Deliver grocery orders within 3 km on a scooter. Must have a valid two-wheeler licence.'],
    ['ss_pharma', 'Pharmacy assistant', 'Wellness Pharmacy', 'FULL_TIME', 18000, 22000, 'month', 'Help customers, manage stock and billing. D.Pharm preferred.'],
    ['tut_kavya', 'Photographer for a house-warming', null, 'FREELANCE', 3000, 5000, 'event', 'Need someone to shoot a 3-hour house-warming ceremony next Sunday. Share your portfolio when you apply.'],
  ];
  let j = 0;
  for (const [posterId, title, companyName, jobType, salaryMin, salaryMax, salaryPeriod, description] of jobs) {
    await prisma.jobPosting.create({ data: { id: tid('job'), posterId, area: AREA, pincode: PIN, title, companyName, jobType, salaryMin, salaryMax, salaryPeriod, description, location: 'Bommanahalli, Bengaluru', createdAt: ago(++j * 7 * H) } });
  }

  // --- goal communities -----------------------------------------------------------------
  const goals = [
    ['tut_goal_walk', 'ss_ananya', '30-day morning walk', 'Walk at least 30 minutes every morning for 30 days. Check in daily and keep your streak alive!', 'Fitness', 30, ['tut_priya', 'tut_meera', 'tut_imran', 'tut_vikram', 'ss_fatima']],
    ['tut_goal_read', 'tut_meera', 'Read 20 pages a day', 'Build a reading habit together. Share what you are reading in your daily check-in.', 'Learning', 21, ['tut_priya', 'tut_kavya', 'ss_fatima']],
    ['tut_goal_sugar', 'tut_priya', 'No sugar for 21 days', 'Cut out added sugar for three weeks. We cheer each other on – no judgement on bad days!', 'Health', 21, ['tut_meera', 'tut_sanjay']],
  ];
  for (const [id, createdById, title, description, category, durationDays, memberIds] of goals) {
    await prisma.goalCommunity.create({ data: { id, createdById, title, description, category, durationDays, createdAt: ago(10 * D) } });
    let s = 9;
    for (const userId of [createdById, ...memberIds]) {
      const streak = Math.max(1, s--);
      await prisma.goalCommunityMember.create({ data: { id: tid('gm'), goalCommunityId: id, userId, currentStreak: streak, longestStreak: streak + 2, lastCheckInDate: ago(20 * H), joinedAt: ago(10 * D) } });
    }
  }

  // --- businesses ------------------------------------------------------------------------
  const cafe = await prisma.businessProfile.create({ data: { id: 'tut_biz_cafe', userId: 'ss_cafe', businessName: 'Brew Corner Café', category: 'Café', description: 'Filter coffee, fresh snacks and cakes since 2019. Free Wi-Fi.', coverImageUrl: img('cafe'), logoUrl: img('coffee'), isVerified: true, profileViews: 342 } });
  const items = [['Filter coffee', 'Strong South Indian filter coffee', 30, 'coffee'], ['Samosa (2 pcs)', 'Hot aloo samosas with chutney', 30, 'samosa'], ['Veg grilled sandwich', 'Cheese, veggies and green chutney', 80, 'sandwich'], ['Chocolate cake slice', 'Baked fresh every morning', 90, 'cake']];
  let v = 120;
  for (const [name, description, price, k] of items) {
    await prisma.businessCatalogItem.create({ data: { id: tid('cat'), businessId: cafe.id, name, description, price, imageUrls: [img(k)], viewCount: (v -= 23) } });
  }
  await prisma.businessBroadcast.create({ data: { id: tid('bc'), businessId: cafe.id, title: 'Weekend combo is back!', body: 'Filter coffee + 2 samosas for ₹60, all weekend.', recipientCount: 48, createdAt: ago(2 * D) } });
  await prisma.businessProfile.create({ data: { id: 'tut_biz_lakshmi', userId: 'ss_lakshmi', businessName: "Lakshmi's Kitchen", category: 'Home kitchen', description: 'Homemade idli/dosa batter, chutneys and podis. Delivered fresh every morning.', coverImageUrl: img('idli'), isVerified: false, profileViews: 87 } });

  // --- persona extras ------------------------------------------------------------------------
  const project = await prisma.project.create({ data: { id: 'tut_project_garden', userId: RAHUL, name: 'Terrace garden makeover', description: 'Turning my bare terrace into a vegetable and herb garden – documenting the journey.', category: 'Gardening', createdAt: ago(12 * D) } });
  await prisma.projectUpdate.create({ data: { id: tid('pu'), projectId: project.id, dayNumber: 1, body: 'Cleared the terrace and bought grow bags, soil and compost.', createdAt: ago(12 * D) } });
  await prisma.projectUpdate.create({ data: { id: tid('pu'), projectId: project.id, dayNumber: 10, body: 'First sprouts! Tomatoes and coriander are coming up nicely.', imageUrl: img('garden'), createdAt: ago(3 * D) } });

  const existingWallet = await prisma.wallet.findUnique({ where: { userId: RAHUL } });
  if (!existingWallet) {
    await prisma.wallet.create({ data: { id: 'tut_wallet_rahul', userId: RAHUL, balanceCoins: 500 } });
  } else {
    await prisma.wallet.update({ where: { userId: RAHUL }, data: { balanceCoins: 500 } });
  }

  await prisma.campaign.create({ data: {
    id: 'tut_campaign_cafe', userId: 'ss_cafe', objective: 'SALES', title: 'Weekend combo at Brew Corner ☕',
    description: 'Filter coffee + 2 samosas for ₹60. Only at Brew Corner Café, Bommanahalli.', imageUrl: img('coffee'),
    ctaUrl: 'https://example.com', targetType: 'NEARBY', targetLatitude: BASE.lat, targetLongitude: BASE.lng, targetRadiusKm: 5,
    budgetInPaise: 50000, status: 'ACTIVE', startDate: ago(1 * D), endDate: ahead(14 * D),
  } });

  console.log('Seeded tutorial content:', { posts: posts.length, stories: stories.length, reels: reels.length, jobs: jobs.length });
}

main()
  .catch((e) => { console.error(e); process.exitCode = 1; })
  .finally(() => prisma.$disconnect());
