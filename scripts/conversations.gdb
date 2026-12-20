extends RefCounted

//Customers take turns saying lines, one line each. 1:2:1
// {order} turns into that speakers order
//To only have one when somebody ordered a certain meal, write it like this instead:
//	{"second": meal, "lines": ["First line", "Second line"]}
//"first" is whoever starts talking, "second" is the other one (use either, or both)
const explodedEgg := preload("res://resources/meals/exploded-egg.tres")

const all := [
    ["What did you order?", "The {order}. You?", "The {order}."],
    ["Is that a pig?", "I think they work here?"],
    ["Do they only cook with microwaves?", "Certainly not gourmet..."],
    ["Been waiting long?", "What year is it again?"],
    ["Did you hear a beep?", "There's always a beep."],
    ["Come here often?", "Only when I'm hungry."],
    ["I could have made this at home.", "But you didn't."],
    ["Nice place.", "Certainly a unique hum about it."],
    {"second": explodedEgg, "lines": ["Are eggs meant to explode?", "I wasn't going to ask."]},
    ["I like the floor.", "It makes my eyes go funny."],
    ["Do you smell burning?", "That means it's nearly ready!"],
    ["My compliments to the chef!", "You haven't eaten yet.", "I'm an optimist!"],
    ["Have you seen our waiter?", "I haven't seen ANY waiter...", "Maybe this place is self serve...?"],
]

//For talking to someone who's busy eating. They answer every line with one of the eatingReplies,
//so only write the side of whoever's talking ("second" is what's being eaten)
const toEating := [
    ["Is it good?"],
    ["Can I try some?"],
    ["Is it hot in the middle?"],
    ["You've got a bit on your chin.", "Other side."],
    ["So, what do you do for work?", "Fascinating."],
    {"second": explodedEgg, "lines": ["Is there any egg left in that egg?"]},
]

const eatingReplies := [
    "Mmph",
    "*cough*",
    "*schlorrrrrp*",
    "Hmm?",
    "*monch*",
]
