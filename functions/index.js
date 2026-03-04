const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

exports.sendNoteNotification = functions.firestore
  .document("notes/{noteId}")
  .onCreate(async (snap, context) => {
    const note = snap.data();

    // Obtener el token del usuario desde Firestore
    const userDoc = await admin.firestore().collection('users').doc('mi_usuario_id').get();
    if (!userDoc.exists) return;

    const userData = userDoc.data();
    const token = userData ? userData.token : null;
    if (!token) return;

    // Construir el mensaje de notificación
    const message = {
      notification: {
        title: "Nueva nota",
        body: `Se creó: ${note.title || "una nota"}`,
      },
      token: token,
    };

    // Enviar la notificación
    await admin.messaging().send(message);
  });