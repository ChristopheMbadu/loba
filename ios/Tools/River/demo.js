const sounds=__SOUNDS__
function standalone(code){
 if(code==='close')return startMenu()
 if(sounds[code]){let a=new Audio(sounds[code]);a.volume=.55;a.play().catch(()=>{})}
}
