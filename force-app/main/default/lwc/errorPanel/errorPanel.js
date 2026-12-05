import { LightningElement, api } from 'lwc';

/**
 * Flattens the different shapes an LWC error can take (Apex, wire adapter,
 * page level, fetch) into a plain list of message strings.
 */
function reduceErrors(errors) {
	const errorList = Array.isArray(errors) ? errors : [errors];

	return errorList
		.filter((error) => !!error)
		.map((error) => {
			if (Array.isArray(error.body)) {
				return error.body.map((bodyItem) => bodyItem.message);
			}
			if (error.body && typeof error.body.message === 'string') {
				return error.body.message;
			}
			if (typeof error.message === 'string') {
				return error.message;
			}
			return error.statusText;
		})
		.reduce((flattened, message) => flattened.concat(message), [])
		.filter((message) => !!message);
}

export default class ErrorPanel extends LightningElement {
	@api errors;
	@api friendlyMessage = 'Something went wrong.';

	get errorMessages() {
		return reduceErrors(this.errors).map((message, index) => ({
			id: `${index}-${message}`,
			message
		}));
	}

	get hasErrors() {
		return this.errorMessages.length > 0;
	}
}
