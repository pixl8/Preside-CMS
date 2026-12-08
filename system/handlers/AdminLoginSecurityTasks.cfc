/**
 * Background tasks for admin login security (password reset email queue).
 *
 * @feature admin
 */
component {

	property name="loginService" inject="loginService";

	/**
	 * Adhoc task entry point: send a prepared resetCmsPassword email.
	 */
	private boolean function sendQueuedResetCmsPassword( event, rc, prc, args={}, logger, progress, task ) {
		loginService.sendResetCmsPasswordEmail(
			  userId     = args.userId     ?: ""
			, resetToken = args.resetToken ?: ""
		);

		return true;
	}

}
