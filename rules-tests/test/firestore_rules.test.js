const { after, before, beforeEach, test } = require('node:test');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  deleteDoc,
  doc,
  serverTimestamp,
  setDoc,
  updateDoc,
} = require('firebase/firestore');

let environment;

before(async () => {
  environment = await initializeTestEnvironment({
    projectId: 'demo-canteengo',
    firestore: {
      rules: readFileSync(join(__dirname, '..', '..', 'firestore.rules'), 'utf8'),
    },
  });
});

after(async () => {
  await environment.cleanup();
});

beforeEach(async () => {
  await environment.clearFirestore();
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/staff-1'), { role: 'staff' });
    await setDoc(doc(db, 'users/student-1'), { role: 'student' });
    await setDoc(doc(db, 'orders/ready-order'), {
      user_id: 'student-1',
      status: 'ready',
      payment_status: 'pending',
    });
    await setDoc(doc(db, 'orders/pending-order'), {
      user_id: 'student-1',
      status: 'pending',
      payment_status: 'pending',
    });
  });
});

test('self-service profile creation cannot grant staff access', async () => {
  const db = environment.authenticatedContext('new-user').firestore();
  const profile = {
    fullname: 'New User',
    email: 'new@example.com',
    role: 'student',
    phone: '',
    address: '',
    photo_url: '',
    created_at: serverTimestamp(),
  };

  await assertSucceeds(setDoc(doc(db, 'users/new-user'), profile));
  const staffDb = environment.authenticatedContext('new-staff').firestore();
  await assertFails(
    setDoc(doc(staffDb, 'users/new-staff'), {
      ...profile,
      role: 'staff',
    }),
  );
  await assertFails(updateDoc(doc(db, 'users/new-user'), { role: 'staff' }));
});

test('orders cannot be created or deleted directly by clients', async () => {
  const studentDb = environment.authenticatedContext('student-1').firestore();
  const staffDb = environment.authenticatedContext('staff-1').firestore();

  await assertFails(
    setDoc(doc(studentDb, 'orders/forged-order'), {
      user_id: 'student-1',
      status: 'pending',
      payment_status: 'pending',
      total_amount: 0,
      items: [],
    }),
  );
  await assertFails(deleteDoc(doc(staffDb, 'orders/ready-order')));
  await assertFails(deleteDoc(doc(studentDb, 'orders/pending-order')));
});

test('staff can mark a ready order paid exactly once', async () => {
  const staffDb = environment.authenticatedContext('staff-1').firestore();

  await assertSucceeds(
    updateDoc(doc(staffDb, 'orders/ready-order'), {
      payment_status: 'paid',
      updated_at: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(staffDb, 'orders/ready-order'), {
      payment_status: 'pending',
      updated_at: serverTimestamp(),
    }),
  );
});

test('students cannot mark orders paid and staff cannot mark pending orders paid', async () => {
  const staffDb = environment.authenticatedContext('staff-1').firestore();
  const studentDb = environment.authenticatedContext('student-1').firestore();

  await assertFails(
    updateDoc(doc(staffDb, 'orders/pending-order'), {
      payment_status: 'paid',
      updated_at: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(doc(studentDb, 'orders/ready-order'), {
      payment_status: 'paid',
      updated_at: serverTimestamp(),
    }),
  );
});
