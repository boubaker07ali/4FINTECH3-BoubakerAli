import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { EntrepriseService } from './entreprise.service';

describe('EntrepriseService', () => {
  it('appelle le Back-End avec une URL relative (/api), jamais localhost:8080', () => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    const service = TestBed.inject(EntrepriseService);
    const http = TestBed.inject(HttpTestingController);

    let noms: string[] = [];
    service.getAll().subscribe(liste => (noms = liste.map(e => e.nom)));
    http.expectOne('/api/entreprise/all').flush([{ id: 1, nom: 'Vermeg', adresse: 'Tunis' }]);

    expect(noms).toEqual(['Vermeg']);
    http.verify();
  });
});
