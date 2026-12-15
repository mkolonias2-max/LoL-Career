extends RefCounted

# Every option is a trade-off; training multipliers last until the next event.
# Unsigned players have a separate set of situations.
const CLUB=[
 {"title":"The extra scrim","body":"Your coach asks everyone to stay late. You have already practiced for hours.","choices":[
 ["Stay and lead the extra scrim","Training +35% for 2 weeks; trust +7; cohesion +4; energy -16",1.35,7,4,-16,0,0],
 ["Review the VOD with your teammates","Training +15%; trust +4; cohesion +7; energy -5",1.15,4,7,-5,2,0],
 ["Take the evening off","Training -10%; trust -3; energy +18; morale +5",.90,-3,0,18,5,0]]},
 {"title":"A disagreement in review","body":"A teammate blames you for a lost fight. The coach asks for your response.","choices":[
 ["Own your mistakes and discuss the call","Training +20%; trust +6; cohesion +9; morale -3",1.2,6,9,0,-3,0],
 ["Present the replay and defend your decision","Training +30%; trust +2; cohesion -4; morale +4",1.3,2,-4,-4,4,0],
 ["Speak to the teammate privately","Training +10%; trust +1; cohesion +12; morale +3",1.1,1,12,0,3,0]]},
 {"title":"The coach's champion request","body":"The coach wants you to practice an unfamiliar style instead of your comfort picks.","choices":[
 ["Commit to the new playbook","Training +45%; trust +9; energy -12; ranked points +20",1.45,9,2,-12,0,4],
 ["Negotiate a balanced practice schedule","Training +25%; trust +4; cohesion +3",1.25,4,3,0,1,0],
 ["Insist on your strengths","Training +15%; trust -7; morale +6; ranked points +40",1.15,-7,-3,0,6,8]]},
 {"title":"Your positional rival","body":"The other player in your position asks to share practice notes and drills.","choices":[
 ["Train together","Training +35%; trust +5; cohesion +9; energy -8",1.35,5,9,-8,0,0],
 ["Compete in a private challenge","Training +50%; trust +1; cohesion -3; energy -14",1.5,1,-3,-14,2,0],
 ["Keep your own schedule","Normal training; cohesion -2; energy +6",1.0,0,-2,6,0,0]]},
 {"title":"A difficult week","body":"The atmosphere at practice is tense. Your teammates are tired and the next fixture matters.","choices":[
 ["Organize a team dinner","Training +5%; cohesion +12; morale +9; energy +6",1.05,2,12,6,9,0],
 ["Request a tactical team session","Training +30%; trust +6; cohesion +5; energy -10",1.3,6,5,-10,0,0],
 ["Focus on solo practice","Training +45%; cohesion -7; energy -12",1.45,0,-7,-12,2,0]]},
 {"title":"A public interview","body":"A reporter asks whether the team's problems are caused by its tactics or individual mistakes.","choices":[
 ["Protect the team and accept responsibility","Trust +5; cohesion +9; morale -4",1.0,5,9,0,-4,0],
 ["Explain the tactical issues respectfully","Training +15%; trust +3; cohesion +2",1.15,3,2,0,0,0],
 ["Say that you deserve a bigger role","Trust -8; cohesion -8; morale +7",1.0,-8,-8,0,7,0]]},
 {"title":"A specialist coach","body":"An experienced positional coach offers a two-week intensive training program.","choices":[
 ["Take the full program","Training +55%; trust +3; energy -18",1.55,3,0,-18,0,0],
 ["Arrange shorter sessions","Training +30%; trust +2; energy -5",1.3,2,0,-5,0,0],
 ["Ask to include the whole team","Training +15%; trust +4; cohesion +10; energy -7",1.15,4,10,-7,0,0]]},
 {"title":"A teammate needs help","body":"A teammate has been struggling and asks for help with practice.","choices":[
 ["Practice with them every evening","Training +20%; cohesion +12; trust +5; energy -12",1.2,5,12,-12,0,0],
 ["Share your notes and review one replay","Training +15%; cohesion +6; trust +3",1.15,3,6,0,0,0],
 ["Prioritize your own drills","Training +45%; cohesion -6; energy -7",1.45,0,-6,-7,0,0]]}]
const FREE=[
 {"title":"The solo queue marathon","body":"A group of high-ranked players invites you to practice together during your scheduled ranked sessions.","choices":[
 ["Join the full practice session","Training +50%; energy -18; ranked points +30",1.5,0,0,-18,0,6],
 ["Focus on replay study between games","Training +30%; energy -6; ranked points +15",1.3,0,0,-6,0,3],
 ["Rest and study replays","Training +15%; energy +15; morale +5",1.15,0,0,15,5,0]]},
 {"title":"An amateur practice group","body":"Five aspiring professionals are looking for someone to join their practice games.","choices":[
 ["Join their structured scrims","Training +40%; energy -10; morale +3",1.4,0,0,-10,3,0],
 ["Ask for a replay review","Training +25%; energy -2",1.25,0,0,-2,0,0],
 ["Practice your comfort pick","Training +15%; ranked points +40",1.15,0,0,0,2,8]]},
 {"title":"An online mentor","body":"A former player offers to analyze your gameplay and suggest a demanding set of drills.","choices":[
 ["Follow the complete program","Training +55%; energy -16",1.55,0,0,-16,0,0],
 ["Work on your weakest skills","Training +35%; energy -5",1.35,0,0,-5,0,0],
 ["Keep a healthy routine","Training +10%; energy +12; morale +6",1.1,0,0,12,6,0]]}]
const MATCH={
 8:{"title":"Early game pressure","body":"Your team can contest the next neutral objective, but the lanes still need attention.","choices":[["Contest and rotate","More objective and skirmish pressure; sacrifice farm"],["Play safely and farm","More CS and lane economy; weaker objective contest"],["Coordinate with teammates","Improve coordinated fights and vision; moderate farm"]]},
 18:{"title":"Mid-game call","body":"The map is opening up. Your team must decide how to use the next few minutes.","choices":[["Force the next fight","More teamfight and objective pressure; less farm"],["Keep farming and pressure lanes","More lane pressure and CS; weaker grouped fights"],["Group and establish vision","More coordinated fights and objective setup"]]},
 24:{"title":"The decisive rotation","body":"Baron is becoming a priority. Your call could determine how the game ends.","choices":[["Commit to Baron pressure","Higher objective control; less lane pressure"],["Trade for side-lane pressure","Better farm and lane pressure; lower objective control"],["Group and protect the carries","Better teamfight coordination and vision"]]}}
