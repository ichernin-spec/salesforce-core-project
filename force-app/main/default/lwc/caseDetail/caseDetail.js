import { LightningElement, track } from 'lwc';
import getCaseList from '@salesforce/apex/CaseController.getCaseList';

export default class CaseDetail extends LightningElement {
    @track cases;
    error;

    connectedCallback() {
        getCaseList()
        .then(result => {this.cases = result;})
        .catch(error => {this.error = error;})
    }
}