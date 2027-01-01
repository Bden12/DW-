# Plan: the passive and element trees' look (step 701)

The owner (Dec 2026): "The UI for the other skill trees in the game need to be improved. They shouldn't be as cool as the ascendancy
tree look wise but they should still look way better."

## Today
- **Passive trees** (34 nodes, one tree per form, `TreeMap`): thin lines and 8-15 px marks on flat black, every form the same aqua,
  the map in a 640 px column beside a mostly empty card; near the start the price tags lie on top of each other and of the nodes.
- **Element trees** (9 nodes, five trees): only a list, though the data already has positions and links.
- **The pages that list the trees**: the same bar-chart icon on every row.

## Where the line to the ascendancy is
The ascendancy keeps: the whole screen, the living 3D creature, moving fire / lava / smoke links, a backdrop that wakes, flashes and rings.
These trees stay **inside the menu panel**, flat and still: an engraved plate, with at most a slow glow. No creature, no full screen, no screen flash.

## The proposal
1. **Room.** On a tree page the map takes about two thirds of the panel and the card one third.
2. **A plate behind the tree.** One shader, tinted by the form or element (`AscendancyLook` accents for the forms, `ElementTrees.COLOR` for
   the elements): dark ground, soft light from the middle that grows with what you own, engraved rings, a fine grain, a dark edge.
3. **Nodes as medals.** Small 12 px, notable 18 px, keystone 27 px; kind by shape as today (circle, diamond, octagon); a rim, a dark bevelled
   face, an icon on each: small = its stat, notable and keystone = its trigger or status. Owned = filled with the tree's colour and a second ring.
4. **Links as channels.** A dark groove with a lit core when owned, half lit when one end is yours; curved along the rings in a form's tree.
5. **Branches named.** A form's three hubs name their third of the plate (data already has them), written small near the hub.
6. **Prices.** The tag only under the node in focus; the others show their state by rim, badge (+ / lock / swap) and brightness.
7. **Header.** Shards to spend as a large number with its icon; keystone gate as a thin bar with words (spent / needed, Ordeal won or not).
8. **Element trees get a map.** The same view; the road climbs from the start at the bottom to the keystone at the top, over three tier bands with their
   names, the secondary tree's stop drawn as a line with words. Cores beside shards in the header. The list stays behind "List view".
9. **The lists of trees.** Each row gets its tree's own colour and emblem, and "4 of 33 nodes".
10. **A node bought.** The link fills over about a third of a second and the node takes light, with a quiet sound. Nothing else moves.
