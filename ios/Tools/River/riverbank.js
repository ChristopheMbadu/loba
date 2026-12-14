// Additional river vocabulary is self-contained. Studio entries win when both exist.
// Each row is Lingala, Swahili, English, French. Audio IDs only come from the native deck.
const riverTerms=[
 ['Mbote','Jambo','Hello','Bonjour'],
 ['Matondo','Asante','Thank you','Merci'],
 ['Mai','Maji','Water','Eau'],
 ['Mbisi','Samaki','Fish','Poisson'],
 ['Nzoku','Tembo','Elephant','Éléphant'],
 ['Makako','Tumbili','Monkey','Singe'],
 ['Ebale','Mto','River','Fleuve'],
 ['Masuwa','Meli','Ship','Navire'],
 ['Bwato','Mtumbwi','Canoe','Pirogue'],
 ['Esanga','Kisiwa','Island','Île'],
 ['Zamba','Msitu','Forest','Forêt'],
 ['Nzete','Mti','Tree','Arbre'],
 ['Ndeke','Ndege','Bird','Oiseau'],
 ['Libanga','Jiwe','Stone','Pierre'],
 ['Libata','Bata','Duck','Canard'],
 ['Mvula','Mvua','Rain','Pluie'],
 ['Sanza','Mwezi','Moon','Lune'],
 ['Monzoto','Nyota','Star','Étoile'],
 ['Mopepe','Upepo','Wind','Vent'],
 ['Likasa','Jani','Leaf','Feuille'],
 ['Fololo','Ua','Flower','Fleur'],
 ['Zando','Soko','Market','Marché'],
 ['Manga','Embe','Mango','Mangue'],
 ['Loso','Mchele','Rice','Riz'],
 ['Mampa','Mkate','Bread','Pain'],
 ['Bilei','Chakula','Food','Nourriture'],
 ['Mbongo','Pesa','Money','Argent'],
 ['Mboka','Kijiji','Village','Village'],
 ['Nzela','Njia','Path','Chemin'],
 ['Mosapi','Kidole','Finger','Doigt'],
 ['Butu','Usiku','Night','Nuit'],
 ['Ntongo','Asubuhi','Morning','Matin'],
 ['Lelo','Leo','Today','Aujourd’hui'],
 ['Sikoyo','Sasa','Now','Maintenant'],
 ['Awa','Hapa','Here','Ici'],
 ['Mosika','Mbali','Far','Loin'],
 ['Zela!','Ngoja!','Wait!','Attends !'],
 ['Yaka!','Njoo!','Come!','Viens !']
]
const riverPhrases=[
 ['Pesa ngai mai','Nipe maji','Give me water','Donne-moi de l’eau'],
 ['Nalingi kolia mbisi','Nataka kula samaki','I want to eat fish','Je veux manger du poisson'],
 ['Nazali na nzala','Nina njaa','I am hungry','J’ai faim'],
 ['Nalingi kosomba mbisi','Nataka kununua samaki','I want to buy fish','Je veux acheter du poisson'],
 ['Nalingi komela mai','Nataka kunywa maji','I want to drink water','Je veux boire de l’eau'],
 ['Nazali kokende na zando','Ninaenda sokoni','I am going to the market','Je vais au marché'],
 ['Nazali na ndako','Niko nyumbani','I am at home','Je suis à la maison'],
 ['Nasombi manga','Nimenunua embe','I bought a mango','J’ai acheté une mangue'],
 ['Tala nzoku!','Angalia tembo!','Look at the elephant!','Regarde l’éléphant !'],
 ['Tala makako!','Angalia tumbili!','Look at the monkey!','Regarde le singe !'],
 ['Tala ebale!','Angalia mto!','Look at the river!','Regarde le fleuve !'],
 ['Mbisi ezali wapi?','Samaki yuko wapi?','Where is the fish?','Où est le poisson ?'],
 ['Bwato ezali wapi?','Mtumbwi uko wapi?','Where is the canoe?','Où est la pirogue ?'],
 ['Zando ezali wapi?','Soko liko wapi?','Where is the market?','Où est le marché ?'],
 ['Zela awa','Ngoja hapa','Wait here','Attends ici'],
 ['Yaka awa','Njoo hapa','Come here','Viens ici'],
 ['Kende na lobɔkɔ ya mwasi','Nenda kushoto','Go left','Va à gauche',-1],
 ['Kende na lobɔkɔ ya mobali','Nenda kulia','Go right','Va à droite',1],
 ['Ezali mosika','Ni mbali','It is far','C’est loin'],
 ['Moninga na ngai','Rafiki yangu','My friend','Mon ami'],
 ['Nakoya lobi','Nitakuja kesho','I will come tomorrow','Je viendrai demain'],
 ['Nasepeli mingi','Nimefurahi sana','I am very happy','Je suis très content'],
 ['Nalembi lelo','Nimechoka leo','I am tired today','Je suis fatigué aujourd’hui'],
 ['Matondo mingi','Asante sana','Thank you very much','Merci beaucoup']
]
function riverBank(deck,code){
 const pool=[]
 deck.words.forEach((w,id)=>{
  if((w.code||deck.code)===code)pool.push({...w,id})
 })
 if(code==='ln'||code==='sw'){
  for(const rows of [riverTerms,riverPhrases])for(const row of rows){
   pool.push({answer:row[code==='ln'?0:1],prompt:row[deck.fr?3:2],id:-1,phrase:rows===riverPhrases,direction:row[4]})
  }
 }
 return pool
}
