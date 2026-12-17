/**
 * Background tasks for admin login security (password reset instructions queue).
 *
 * @feature admin
 */
component {

	property name="loginService" inject="loginService";

	/**
	 * Adhoc task entry point: look up the user and send password reset instructions if eligible.
	 */
	private boolean function sendQueuedPasswordResetInstructions( event, rc, prc, args={}, logger, progress, task ) {
		loginService.sendPasswordResetInstructions(
			  loginId   = args.loginId   ?: ""
			, ipAddress = args.ipAddress ?: ""
		);

		return true;
	}

}
