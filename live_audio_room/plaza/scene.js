import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
const status=document.querySelector('#status');
const scene=new THREE.Scene();
scene.background=new THREE.Color(0xaed9fb);
scene.fog=new THREE.Fog(0xaed9fb,23,65);
const camera=new THREE.PerspectiveCamera(48,innerWidth/innerHeight,.1,80);
const renderer=new THREE.WebGLRenderer({antialias:true,powerPreference:'low-power'});
renderer.setSize(innerWidth,innerHeight);renderer.setPixelRatio(Math.min(devicePixelRatio,1.4));
renderer.outputColorSpace=THREE.SRGBColorSpace;
document.body.prepend(renderer.domElement);
scene.add(new THREE.HemisphereLight(0xffffff,0x9a83aa,2.5));
const sun=new THREE.DirectionalLight(0xfff1d5,2.1);sun.position.set(-8,16,8);scene.add(sun);
const material=color=>new THREE.MeshStandardMaterial({color,roughness:.85});
function mesh(geometry,color,x,y,z,parent=scene){const m=new THREE.Mesh(geometry,material(color));m.position.set(x,y,z);parent.add(m);return m;}
mesh(new THREE.CylinderGeometry(14,14,.25,64),0x98c881,0,-.18,0);
mesh(new THREE.CylinderGeometry(9,9,.13,64),0xe9c9c4,0,-.05,0);
const ring=mesh(new THREE.RingGeometry(5.8,6.0,64),0xffe9b4,0,.03,0);ring.rotation.x=-Math.PI/2;
const ring2=mesh(new THREE.RingGeometry(3.4,3.55,64),0xfff0ce,0,.035,0);ring2.rotation.x=-Math.PI/2;
for(let i=0;i<16;i++){const a=i*Math.PI/8;mesh(new THREE.SphereGeometry(.22,12,8),i%2?0xffd34f:0xf67cab,Math.cos(a)*9.7,.18,Math.sin(a)*9.7);}
const loader=new GLTFLoader();
function load(key){const b=atob(window.BAYLO_MODELS[key]);return new Promise((resolve,reject)=>loader.parse(Uint8Array.from(b,c=>c.charCodeAt(0)).buffer,'',resolve,reject));}
function sized(gltf,height,x,z){const group=new THREE.Group();const object=gltf.scene;object.updateMatrixWorld(true);const box=new THREE.Box3().setFromObject(object);const size=box.getSize(new THREE.Vector3());const scale=height/Math.max(size.y,.01);object.scale.multiplyScalar(scale);object.updateMatrixWorld(true);const b=new THREE.Box3().setFromObject(object);object.position.sub(new THREE.Vector3((b.min.x+b.max.x)/2,b.min.y,(b.min.z+b.max.z)/2));group.add(object);group.position.set(x,.025,z);scene.add(group);return {group,object,animations:gltf.animations};}
let avatar=null,alternate=null,active=null,action=null,mixer=null,walking=false;
function setAvatar(obj){if(active)active.group.visible=false;const position=active?active.group.position.clone():new THREE.Vector3(0,.025,5);active=obj;active.group.visible=true;active.group.position.copy(position);mixer=new THREE.AnimationMixer(active.object);action=null;walking=false;animateClip(false);}
function animateClip(move){if(!active||!mixer)return;const clips=active.animations;const clip=clips.find(c=>move?/walk|run/i.test(c.name):/idle|stand/i.test(c.name))||clips[0];if(!clip)return;const next=mixer.clipAction(clip);if(next===action)return;if(action)action.fadeOut(.18);next.reset().fadeIn(.18).play();action=next;}
function kiosk(x,z,color,label){const base=mesh(new THREE.BoxGeometry(3.3,2.0,2.5),0xffe3bd,x,1,z);const roof=mesh(new THREE.ConeGeometry(2.65,1.4,4),color,x,2.7,z);roof.rotation.y=Math.PI/4;const front=mesh(new THREE.BoxGeometry(2.9,.52,.08),color,x,2.05,z+1.29);const canvas=document.createElement('canvas');canvas.width=512;canvas.height=128;const ctx=canvas.getContext('2d');ctx.fillStyle='#fff';ctx.font='bold 55px sans-serif';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(label,256,64);const tex=new THREE.CanvasTexture(canvas);const sign=new THREE.Mesh(new THREE.PlaneGeometry(2.7,.67),new THREE.MeshBasicMaterial({map:tex,transparent:true}));sign.position.set(x,2.05,z+1.35);scene.add(sign);}
kiosk(-5,-4,0xa667d7,'DJ Kafe');kiosk(5,-4,0xef789d,'Parti Alanı');
const gifts=[];
function gift(){if(!active||gifts.length>5)return;const g=new THREE.Group();mesh(new THREE.BoxGeometry(.65,.65,.65),0xf26d91,0,0,0,g);mesh(new THREE.BoxGeometry(.13,.68,.68),0xffd65e,0,0,0,g);mesh(new THREE.BoxGeometry(.68,.68,.13),0xffd65e,0,0,0,g);mesh(new THREE.BoxGeometry(.85,.17,.85),0xff9db8,0,.35,0,g);g.position.copy(active.group.position);g.position.y=1.3;scene.add(g);gifts.push({g,t:0});}
document.querySelector('#gift').onclick=gift;
document.querySelector('#avatar').onclick=()=>{if(avatar&&alternate)setAvatar(active===avatar?alternate:avatar);};
const buttons=document.querySelectorAll('[data-dir]');const held=new Set();
for(const b of buttons){const d=b.dataset.dir;b.addEventListener('pointerdown',e=>{e.preventDefault();b.setPointerCapture(e.pointerId);held.add(d);});for(const event of ['pointerup','pointercancel','lostpointercapture'])b.addEventListener(event,()=>held.delete(d));}
window.addEventListener('blur',()=>held.clear());
window.addEventListener('resize',()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight);});
const clock=new THREE.Clock();
camera.position.set(9,11,13);camera.lookAt(0,0,0);
async function init(){const [a,b,p,f,t]=await Promise.all(['avatar','alternate','pet','fountain','tree'].map(load));avatar=sized(a,1.7,0,5);alternate=sized(b,1.7,0,5);alternate.group.visible=false;const pet=sized(p,.8,-2,3);sized(f,1.3,0,0);for(const [x,z] of [[-8,-7],[8,-7],[-9,2],[9,2]])sized({scene:t.scene.clone(true),animations:[]},3.3,x,z);setAvatar(avatar);status.textContent='3D yerel önizleme · hareket etmek için yön tuşları';}
init().catch(e=>{status.textContent='3D model yüklenemedi';console.error(e);});
function frame(){requestAnimationFrame(frame);const dt=Math.min(clock.getDelta(),.05);if(active){const dx=(held.has('right')?1:0)-(held.has('left')?1:0),dz=(held.has('down')?1:0)-(held.has('up')?1:0);const moving=dx!==0||dz!==0;if(moving!==walking){walking=moving;animateClip(moving);}if(moving){const length=Math.hypot(dx,dz);const v=active.group.position;const x=v.x+dx/length*dt*3,z=v.z+dz/length*dt*3;if(Math.hypot(x,z)<8.6&&Math.hypot(x,z)>1.3){v.x=x;v.z=z;}active.group.rotation.y=Math.atan2(dx,dz);}mixer?.update(dt);const pos=active.group.position;camera.position.lerp(new THREE.Vector3(pos.x+8,10,pos.z+10),.055);camera.lookAt(pos.x*.6,.65,pos.z*.6);}
for(let i=gifts.length-1;i>=0;i--){const item=gifts[i];item.t+=dt;item.g.position.y+=dt*.65;item.g.rotation.y+=dt*2.8;item.g.scale.setScalar(Math.max(.02,Math.sin(Math.min(1,item.t/2.2)*Math.PI)));if(item.t>=2.2){scene.remove(item.g);gifts.splice(i,1);}}
renderer.render(scene,camera);}
frame();
