const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

admin.initializeApp();

exports.deleteUserAccount = onCall(async (request) => {
  // Check login
  if (!request.auth) {
    throw new HttpsError(
      "unauthenticated",
      "Please login first."
    );
  }

  const adminUid = request.auth.uid;
  const targetUid = request.data.userId;

  // Validate user ID
  if (!targetUid || typeof targetUid !== "string") {
    throw new HttpsError(
      "invalid-argument",
      "Invalid user ID."
    );
  }

  // Prevent deleting own account
  if (adminUid === targetUid) {
    throw new HttpsError(
      "permission-denied",
      "You cannot delete your own account."
    );
  }

  // Verify admin role
  const adminDoc = await admin
    .firestore()
    .collection("users")
    .doc(adminUid)
    .get();

  if (!adminDoc.exists || adminDoc.data().role !== "admin") {
    throw new HttpsError(
      "permission-denied",
      "Only admins can delete accounts."
    );
  }

  // Get target user
  const targetDoc = await admin
    .firestore()
    .collection("users")
    .doc(targetUid)
    .get();

  if (!targetDoc.exists) {
    throw new HttpsError(
      "not-found",
      "User not found."
    );
  }

  const targetRole = targetDoc.data().role;

  // Protect admin accounts
  if (targetRole === "admin") {
    throw new HttpsError(
      "permission-denied",
      "Admin accounts cannot be deleted."
    );
  }

  // Only staff and students can be deleted
  if (targetRole !== "student" && targetRole !== "staff") {
    throw new HttpsError(
      "failed-precondition",
      "Invalid user role."
    );
  }

  // Delete Firebase Authentication account
  await admin.auth().deleteUser(targetUid);

  // Delete Firestore user document
  await admin
    .firestore()
    .collection("users")
    .doc(targetUid)
    .delete();

  return {
    success: true,
    message: "User deleted successfully."
  };
});