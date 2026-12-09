(function(){
 var tabs=Array.prototype.slice.call(document.querySelectorAll('[data-tab]'));
 function select(name){if(name!=='changelog')name='details';tabs.forEach(function(tab){var active=tab.getAttribute('data-tab')===name;tab.classList.toggle('active',active);tab.setAttribute('aria-selected',active?'true':'false');var panel=document.getElementById(tab.getAttribute('data-tab'));if(panel)panel.hidden=!active;});}
 tabs.forEach(function(tab){tab.setAttribute('role','tab');tab.addEventListener('click',function(event){event.preventDefault();var name=tab.getAttribute('data-tab');select(name);history.replaceState(null,'','#'+name);});});
 select(location.hash.slice(1));
 var box=document.querySelector('.lightbox'),previous;
 if(!box)return;
 function close(){box.hidden=true;document.body.style.overflow='';box.querySelector('img').removeAttribute('src');if(previous)previous.focus();}
 Array.prototype.forEach.call(document.querySelectorAll('[data-screenshot]'),function(link){link.addEventListener('click',function(event){event.preventDefault();previous=link;var image=box.querySelector('img');image.src=link.href;image.alt=link.querySelector('img').alt;box.hidden=false;document.body.style.overflow='hidden';box.querySelector('button').focus();});});
 box.querySelector('button').addEventListener('click',close);box.addEventListener('click',function(event){if(event.target===box)close();});document.addEventListener('keydown',function(event){if(!box.hidden&&event.key==='Escape')close();if(!box.hidden&&event.key==='Tab'){event.preventDefault();box.querySelector('button').focus();}});
})();
