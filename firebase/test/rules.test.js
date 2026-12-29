import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { collection, deleteDoc, doc, getDoc, getDocs, query, setDoc, updateDoc, where } from 'firebase/firestore';

let env;
const as = (uid) => (uid ? env.authenticatedContext(uid) : env.unauthenticatedContext()).firestore();
const listing = { title: 'Board', price: 10, location: 'K', details: '', phone: '0700000000', condition: 'Used', image: '', ownerId: 'ann', ownerName: 'Ann', status: 'pending', createdAt: 1 };
const order = { type: 'product', items: [{ id: 'p1', name: 'X', price: 5, qty: 1 }], total: 5, name: 'Ann', phone: '0700000000', address: 'K', note: '', userId: 'ann', status: 'new', createdAt: 1 };
const ask = { text: 'Spark 7', userId: 'ann', name: 'Ann', phone: '', status: 'new', reply: '', createdAt: 1 };
const tech = { name: 'Ann', phone: '0700000000', location: 'K', skill: 'x', status: 'pending', createdAt: 1 };

before(async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-repair-link', firestore: { rules: readFileSync('firestore.rules', 'utf8') } });
});
after(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (c) => {
    const d = c.firestore();
    await setDoc(doc(d, 'admins/boss'), {});
    await setDoc(doc(d, 'users/ann'), { name: 'Ann', phone: '', email: 'a@x.y', createdAt: 1 });
    await setDoc(doc(d, 'users/bad'), { name: 'Bad', phone: '', email: 'b@x.y', createdAt: 1, blocked: true });
    await setDoc(doc(d, 'parts/p'), { name: 'Display' });
    await setDoc(doc(d, 'listings/live'), { ...listing, status: 'approved' });
    await setDoc(doc(d, 'listings/wait'), listing);
    await setDoc(doc(d, 'orders/o'), order);
  });
});

test('content: guests read, only admins write', async () => {
  await assertSucceeds(getDocs(collection(as(null), 'parts')));
  await assertFails(setDoc(doc(as('ann'), 'parts/x'), { name: 'x' }));
  await assertSucceeds(setDoc(doc(as('boss'), 'parts/x'), { name: 'x' }));
  await assertSucceeds(deleteDoc(doc(as('boss'), 'parts/p')));
});
test('nobody can make themselves an admin', async () => {
  await assertFails(setDoc(doc(as('ann'), 'admins/ann'), {}));
  await assertFails(setDoc(doc(as('boss'), 'admins/ann'), {}));
  await assertSucceeds(getDoc(doc(as('ann'), 'admins/ann')));
  await assertFails(getDoc(doc(as('ann'), 'admins/boss')));
});
test('profiles are private and cannot be unblocked by their owner', async () => {
  await assertSucceeds(setDoc(doc(as('new'), 'users/new'), { name: 'N', phone: '1', email: 'n@x.y', createdAt: 1 }));
  await assertFails(getDoc(doc(as('ann'), 'users/bad')));
  await assertFails(getDocs(collection(as('ann'), 'users')));
  await assertSucceeds(getDocs(collection(as('boss'), 'users')));
  await assertSucceeds(setDoc(doc(as('ann'), 'users/ann'), { name: 'Ann B', phone: '2', email: 'a@x.y' }, { merge: true }));
  await assertSucceeds(updateDoc(doc(as('bad'), 'users/bad'), { name: 'Still bad' }));
  await assertFails(updateDoc(doc(as('bad'), 'users/bad'), { blocked: false }));
  await assertFails(deleteDoc(doc(as('bad'), 'users/bad')));
  await assertSucceeds(updateDoc(doc(as('boss'), 'users/ann'), { blocked: false }));
  await assertSucceeds(deleteDoc(doc(as('ann'), 'users/ann')));
});
test('listings need approval', async () => {
  const live = query(collection(as(null), 'listings'), where('status', '==', 'approved'));
  await assertSucceeds(getDocs(live));
  await assertFails(getDocs(collection(as('ann'), 'listings')));
  await assertSucceeds(getDocs(query(collection(as('ann'), 'listings'), where('ownerId', '==', 'ann'))));
  await assertFails(getDoc(doc(as('zed'), 'listings/wait')));
  await assertSucceeds(setDoc(doc(as('ann'), 'listings/n'), listing));
  await assertFails(setDoc(doc(as('ann'), 'listings/m'), { ...listing, status: 'approved' }));
  await assertFails(setDoc(doc(as('ann'), 'listings/m'), { ...listing, ownerId: 'zed' }));
  await assertFails(setDoc(doc(as('bad'), 'listings/m'), { ...listing, ownerId: 'bad' }));
  await assertFails(updateDoc(doc(as('ann'), 'listings/wait'), { status: 'approved' }));
  await assertFails(updateDoc(doc(as('ann'), 'listings/live'), { price: 1 }));
  await assertSucceeds(updateDoc(doc(as('ann'), 'listings/live'), { status: 'sold' }));
  await assertSucceeds(updateDoc(doc(as('boss'), 'listings/wait'), { status: 'approved' }));
  await assertFails(deleteDoc(doc(as('zed'), 'listings/wait')));
  await assertSucceeds(deleteDoc(doc(as('ann'), 'listings/wait')));
});
test('listings go live at once only when the admin allows it', async () => {
  const live = { ...listing, status: 'approved' };
  await assertSucceeds(setDoc(doc(as('boss'), 'settings/app'), { autoApprove: false }));
  await assertFails(setDoc(doc(as('ann'), 'listings/a'), live));
  await assertFails(setDoc(doc(as('ann'), 'settings/app'), { autoApprove: true }));
  await assertSucceeds(updateDoc(doc(as('boss'), 'settings/app'), { autoApprove: true }));
  await assertSucceeds(setDoc(doc(as('ann'), 'listings/a'), live));
  await assertFails(setDoc(doc(as('ann'), 'listings/b'), { ...live, ownerId: 'zed' }));
  await assertFails(setDoc(doc(as('bad'), 'listings/b'), { ...live, ownerId: 'bad' }));
});
test('orders and questions stay between the user and the admin', async () => {
  await assertSucceeds(setDoc(doc(as('ann'), 'orders/n'), order));
  await assertFails(setDoc(doc(as(null), 'orders/m'), order));
  await assertFails(setDoc(doc(as('ann'), 'orders/m'), { ...order, status: 'done' }));
  await assertFails(getDoc(doc(as('zed'), 'orders/o')));
  await assertFails(updateDoc(doc(as('ann'), 'orders/o'), { status: 'done' }));
  await assertSucceeds(getDocs(query(collection(as('ann'), 'orders'), where('userId', '==', 'ann'))));
  await assertSucceeds(updateDoc(doc(as('boss'), 'orders/o'), { status: 'confirmed' }));
  await assertSucceeds(setDoc(doc(as('ann'), 'requests/n'), ask));
  await assertFails(setDoc(doc(as('ann'), 'requests/m'), { ...ask, reply: 'hi' }));
  await assertSucceeds(updateDoc(doc(as('boss'), 'requests/n'), { reply: 'ok', status: 'done' }));
});
test('technicians: every edit goes back for approval', async () => {
  await assertSucceeds(setDoc(doc(as('ann'), 'technicians/ann'), tech));
  await assertFails(setDoc(doc(as('ann'), 'technicians/ann'), { ...tech, status: 'approved' }));
  await assertSucceeds(updateDoc(doc(as('boss'), 'technicians/ann'), { status: 'approved' }));
  await assertSucceeds(getDocs(query(collection(as(null), 'technicians'), where('status', '==', 'approved'))));
  await assertSucceeds(setDoc(doc(as('ann'), 'technicians/ann'), tech, { merge: true }));
  await assertSucceeds(deleteDoc(doc(as('ann'), 'technicians/ann')));
});
