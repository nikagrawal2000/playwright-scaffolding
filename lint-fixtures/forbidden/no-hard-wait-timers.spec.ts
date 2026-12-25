import { setTimeout as sleep } from 'node:timers/promises';
import { expect, test } from '../../../fixtures/pom/test-options';

test.describe('forbidden: no-hard-wait (timers/promises)', () => {
    test('no-hard-wait-timers', { tag: '@smoke' }, async ({ page }) => {
        await sleep(500);
        await expect(page).toHaveURL(/./);
    });
});
